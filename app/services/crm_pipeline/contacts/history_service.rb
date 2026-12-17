# One chronological story per contact: conversations, deals and their stage
# moves, proposals, Pix charges and payments, finance entries, tasks and
# internal notes, newest first.
#
# Paging is a keyset over (time, source rank, record id), so pages never skip
# or repeat an event, whatever the volume, and older events stay reachable.
# Each source is read with the same cursor and capped at one page, then the
# sources are merged: the newest page overall is always inside the newest page
# of each source, so this costs one indexed query per source and page.
#
# Every source goes through CrmPipeline::Contacts::Scope, which applies the
# tenant, the member's deal visibility, inbox permissions and the modules
# switched on. Each event has a stable `key` (kind + record id).
class CrmPipeline::Contacts::HistoryService
  DEFAULT_PER_PAGE = 30
  MAX_PER_PAGE = 50
  CATEGORIES = %w[conversations sales finance tasks notes].freeze

  Source = Struct.new(:rank, :kind, :category, :column, :relation, :builder, keyword_init: true)
  Cursor = Struct.new(:usec, :rank, :id)

  pattr_initialize [:scope!, { cursor: nil, per_page: nil, categories: nil, deal_id: nil }]

  def perform
    events = sources.flat_map { |source| read(source) } + last_message_events
    events.sort_by! { |event| [-event[:usec], -event[:rank], -event[:record_id]] }
    page = events.first(limit)
    {
      events: page.map { |event| event.except(:usec, :rank, :record_id) },
      next_cursor: events.size > limit ? encode(page.last) : nil
    }
  end

  private

  def limit
    @limit ||= per_page.to_i.positive? ? [per_page.to_i, MAX_PER_PAGE].min : DEFAULT_PER_PAGE
  end

  def wanted?(category)
    categories.blank? || Array(categories).include?(category)
  end

  def deal_filter
    @deal_filter ||= deal_id.present? ? scope.deals.where(id: deal_id).pluck(:id) : nil
  end

  def for_deal(relation)
    deal_filter ? relation.where(deal_id: deal_filter) : relation
  end

  def sources
    conversation_sources + deal_sources + note_sources + proposal_sources + pix_sources + task_sources + finance_sources
  end

  def conversation_sources
    [Source.new(rank: 1, kind: 'conversation_started', category: 'conversations', column: :created_at,
                relation: conversations.includes(:inbox), builder: method(:conversation_data))]
  end

  def deal_sources
    changes = DealStageChange.where(account_id: scope.account.id, deal_id: deals.select(:id)).includes(:from_stage, :to_stage, :changed_by)
    [
      Source.new(rank: 3, kind: 'deal_created', category: 'sales', column: :created_at, relation: deals, builder: method(:deal_data)),
      Source.new(rank: 4, kind: 'stage_changed', category: 'sales', column: :changed_at, relation: changes,
                 builder: method(:stage_change_data))
    ]
  end

  def note_sources
    [Source.new(rank: 9, kind: 'note_created', category: 'notes', column: :created_at,
                relation: deal_filter ? Note.none : scope.notes.includes(:user), builder: method(:note_data))]
  end

  def proposal_sources
    relation = for_deal(scope.proposals)
    { proposal_created: :created_at, proposal_sent: :sent_at, proposal_accepted: :accepted_at, proposal_rejected: :rejected_at }
      .each_with_index.map do |(kind, column), index|
      Source.new(rank: 10 + index, kind: kind.to_s, category: 'sales', column: column, relation: relation,
                 builder: method(:proposal_data))
    end
  end

  def pix_sources
    relation = for_deal(scope.pix_charges)
    [
      Source.new(rank: 20, kind: 'pix_created', category: 'finance', column: :created_at, relation: relation, builder: method(:pix_data)),
      Source.new(rank: 21, kind: 'pix_paid', category: 'finance', column: :paid_at, relation: relation, builder: method(:pix_data))
    ]
  end

  def task_sources
    relation = for_deal(scope.tasks)
    [
      Source.new(rank: 30, kind: 'task_created', category: 'tasks', column: :created_at, relation: relation, builder: method(:task_data)),
      Source.new(rank: 31, kind: 'task_completed', category: 'tasks', column: :completed_at, relation: relation, builder: method(:task_data))
    ]
  end

  # Entries a paid Pix created are told by the pix_paid event already.
  def finance_sources
    relation = for_deal(scope.finance_transactions).where(pix_charge_id: nil)
    [Source.new(rank: 40, kind: 'finance_recorded', category: 'finance', column: :created_at, relation: relation,
                builder: method(:finance_data))]
  end

  def conversations
    relation = scope.conversations
    return relation unless deal_filter

    relation.where(id: DealConversation.where(account_id: scope.account.id, deal_id: deal_filter).select(:conversation_id))
  end

  def deals
    deal_filter ? scope.deals.where(id: deal_filter) : scope.deals
  end

  def read(source)
    return [] unless wanted?(source.category)

    table = source.relation.klass.arel_table
    relation = source.relation.where.not(source.column => nil)
    relation = after_cursor(relation, table, source) if cursor_value
    relation.reorder(source.column => :desc, :id => :desc).limit(limit + 1).map do |record|
      event(source, record, record.public_send(source.column))
    end
  end

  # Strictly older than the cursor in (time, rank, id) order.
  def after_cursor(relation, table, source)
    time = cursor_time
    column = table[source.column]
    if source.rank < cursor_value.rank
      relation.where(column.lteq(time))
    elsif source.rank > cursor_value.rank
      relation.where(column.lt(time))
    else
      relation.where(column.lt(time).or(column.eq(time).and(table[:id].lt(cursor_value.id))))
    end
  end

  def event(source, record, time)
    usec = (time.to_r * 1_000_000).to_i
    {
      key: "#{source.kind}:#{record.id}", kind: source.kind, category: source.category, at: time.to_i,
      deal_id: record.try(:deal_id) || (record.is_a?(Deal) ? record.id : nil),
      data: source.builder.call(record), usec: usec, rank: source.rank, record_id: record.id
    }
  end

  # The latest public message of each conversation, in one query.
  def last_message_events
    return [] unless wanted?('conversations')

    messages = Message.where(account_id: scope.account.id, conversation_id: conversations.select(:id), private: false,
                             message_type: %i[incoming outgoing])
                      .select('DISTINCT ON (messages.conversation_id) messages.*')
                      .reorder('messages.conversation_id, messages.created_at DESC, messages.id DESC')
                      .includes(conversation: :inbox)
    source = Source.new(rank: 2, kind: 'last_message', category: 'conversations', column: :created_at)
    messages.filter_map do |message|
      next unless before_cursor?(message.created_at, source.rank, message.id)

      event(source, message, message.created_at).merge(data: message_data(message))
    end
  end

  def before_cursor?(time, rank, id)
    return true unless cursor_value

    [(time.to_r * 1_000_000).to_i, rank, id].<=>([cursor_value.usec, cursor_value.rank, cursor_value.id]).negative?
  end

  def cursor_time
    Time.zone.at(Rational(cursor_value.usec, 1_000_000))
  end

  def cursor_value
    return @cursor_value if defined?(@cursor_value)

    parts = cursor.to_s.split('-')
    @cursor_value = parts.size == 3 && parts.all? { |part| part.match?(/\A\d+\z/) } ? Cursor.new(*parts.map(&:to_i)) : nil
  end

  def encode(event)
    "#{event[:usec]}-#{event[:rank]}-#{event[:record_id]}"
  end

  def conversation_data(conversation)
    { conversation_id: conversation.display_id, channel_type: conversation.inbox&.channel_type, inbox: conversation.inbox&.name }
  end

  def message_data(message)
    conversation_data(message.conversation).merge(incoming: message.incoming?, preview: message.content.to_s.truncate(140))
  end

  def deal_data(deal)
    { deal_id: deal.id, name: deal.name, value: deal.value.to_f, currency: deal.currency, source: deal.source }
  end

  def stage_change_data(change)
    { from: change.from_stage&.name, to: change.to_stage&.name, status: Deal.statuses.key(change.to_status),
      from_status: Deal.statuses.key(change.from_status), by: change.changed_by&.name, note: change.note }
  end

  def note_data(note)
    { note_id: note.id, preview: note.content.to_s.truncate(200), by: note.user&.name }
  end

  def proposal_data(proposal)
    { proposal_id: proposal.id, number: proposal.number, title: proposal.title, total: proposal.total.to_f,
      currency: proposal.currency, status: proposal.status }
  end

  def pix_data(charge)
    { charge_id: charge.id, amount: charge.amount.to_f, description: charge.description, status: charge.status }
  end

  def task_data(task)
    { task_id: task.id, title: task.title, due_at: task.due_at.to_i }
  end

  def finance_data(entry)
    { transaction_id: entry.id, amount: entry.amount.to_f, kind: entry.kind, status: entry.status, description: entry.description }
  end
end
