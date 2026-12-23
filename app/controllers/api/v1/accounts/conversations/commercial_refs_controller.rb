# Live status of the proposals and Pix charges whose public links were sent in
# this conversation, keyed by message. The message itself is never changed:
# links are matched by their unique public token, so messages sent before this
# existed (and drafts typed by hand) are covered too. Records the member may
# not see come back as unavailable; deleted ones simply do not match.
class Api::V1::Accounts::Conversations::CommercialRefsController < Api::V1::Accounts::Conversations::BaseController
  TOKEN = '[A-Za-z0-9_-]{16,40}'.freeze
  LINK = %r{/(p|pix)/(#{TOKEN})}
  MESSAGES_LIMIT = 300

  def index
    render json: { payload: refs }
  end

  private

  def messages
    @messages ||= @conversation.messages.where(private: false)
                               .where('messages.content ~ ?', "/(p|pix)/#{TOKEN}")
                               .reorder(created_at: :desc).limit(MESSAGES_LIMIT).pluck(:id, :content)
  end

  def links
    @links ||= messages.flat_map do |id, content|
      content.to_s.scan(LINK).map { |kind, token| { message_id: id, type: kind == 'p' ? 'proposal' : 'pix_charge', token: token } }
    end.uniq
  end

  def scope
    @scope ||= CrmPipeline::Contacts::Scope.new(account_user: Current.account_user, contact: @conversation.contact)
  end

  # A charge made from a proposal follows the proposal's deal.
  def deal_of(record)
    record.deal_id || (record.is_a?(PixCharge) ? record.proposal&.deal_id : nil)
  end

  def visible_deal_ids
    @visible_deal_ids ||= scope.visible_deals.where(id: records.values.filter_map { |record| deal_of(record) }).pluck(:id)
  end

  def records
    @records ||= by_token('proposal', 'proposals', Current.account.proposals)
                 .merge(by_token('pix_charge', 'pix', Current.account.pix_charges.includes(:proposal)))
  end

  def by_token(type, feature, relation)
    tokens = links.select { |link| link[:type] == type }.pluck(:token)
    return {} if tokens.empty? || !scope.module?(feature)

    relation.where(public_token: tokens).index_by { |record| [type, record.public_token] }
  end

  def refs
    links.filter_map do |link|
      record = records[[link[:type], link[:token]]]
      next if record.nil?

      base = { message_id: link[:message_id], type: link[:type], id: record.id }
      next base.merge(available: false) unless available?(record)

      base.merge(available: true).merge(link[:type] == 'proposal' ? proposal_json(record) : charge_json(record))
    end
  end

  def available?(record)
    deal_id = deal_of(record)
    return false if deal_id && visible_deal_ids.exclude?(deal_id)

    record.is_a?(Proposal) || visible_charge_ids.include?(record.id)
  end

  # The payment status of a colleague's sale stays private (Finance::Access).
  def visible_charge_ids
    @visible_charge_ids ||= scope.payments.pix_charges.where(id: records.values.grep(PixCharge).map(&:id)).pluck(:id)
  end

  def proposal_json(proposal)
    { status: proposal.status, number: proposal.number, title: proposal.title, total: proposal.total.to_f,
      currency: proposal.currency, valid_until: proposal.valid_until&.iso8601, accepted_at: proposal.accepted_at&.to_i,
      deal_id: proposal.deal_id }
  end

  def charge_json(charge)
    { status: charge.status, overdue: charge.overdue?, amount: charge.amount.to_f, expires_at: charge.expires_at&.to_i,
      paid_at: charge.paid_at&.to_i, deal_id: charge.deal_id }
  end
end
