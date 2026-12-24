# Everything a person does to a condition: write, confirm, publish, turn off, reject. One lock on
# the account's book makes two people (or two tabs) take turns, and publishing is the only step
# that moves the book's number.
#
#   desk = CommercialRules::Desk.new(account, user)
#   desk.save(nil, kind: 'fee', name: 'Matrícula', terms: {...})
#   desk.confirm(rule, lock_version: 3)
#   desk.publish([rule])
class CommercialRules::Desk
  class Stale < StandardError; end

  class Invalid < StandardError
    attr_reader :errors

    def initialize(errors)
      @errors = errors
      super('invalid')
    end
  end

  def initialize(account, user)
    @account = account
    @user = user
  end

  # rule: nil for a new one. What is in force stays in force until the change is published.
  def save(rule, kind:, name:, terms:, lock_version: nil)
    locked do
      rule&.reload
      current = rule&.current
      verify!(current, lock_version) if rule
      revision = rule&.working || new_revision(rule, current)
      revision.assign_attributes(content(kind, name, terms).merge(status: 'draft', confirmed_by: nil, confirmed_at: nil))
      revision.save!
      revision.commercial_rule
    end
  end

  def confirm(rule, lock_version: nil)
    change(rule, %w[suggested draft], lock_version) do |revision|
      check!(revision)
      revision.update!(status: 'confirmed', confirmed_by: @user, confirmed_at: Time.current)
    end
  end

  # Turns down a suggestion, or throws away a change not published yet.
  # reason: outdated (the text no longer holds), duplicate or not_a_rule.
  def reject(rule, reason: nil, lock_version: nil)
    change(rule, CommercialRuleRevision::WORKING, lock_version) do |revision|
      source = reason.present? ? revision.source.merge('rejected_as' => reason) : revision.source
      revision.update!(status: 'rejected', source: source, closed_by: @user, closed_at: Time.current)
    end
  end

  def disable(rule, lock_version: nil)
    change(rule, %w[published], lock_version) do |revision|
      revision.update!(status: 'disabled', closed_by: @user, closed_at: Time.current)
      turn_page
    end
  end

  # All or none: the conditions of one page go into force together.
  # versions: { rule id => lock_version } the person was looking at.
  def publish(rules, versions: {})
    locked do
      revisions = rules.map { |rule| publishable!(rule.reload, versions[rule.id]) }
      clashes = CommercialRules::Clashes.new(@account).between(revisions)
      raise Invalid, clashes if clashes.any?

      revisions.each { |revision| put_in_force(revision) }
      turn_page if revisions.any?
      revisions
    end
  end

  private

  def locked
    book = CommercialRuleBook.for(@account)
    book.with_lock do
      @book = book
      yield
    end
  end

  def turn_page
    @book.update!(version: @book.version + 1)
  end

  def change(rule, statuses, lock_version)
    locked do
      rule.reload
      revision = rule.revisions.select { |item| item.status.in?(statuses) }.max_by(&:number)
      raise Stale if revision.nil?

      verify!(revision, lock_version)
      yield revision
      rule.reload
    end
  end

  def verify!(revision, lock_version)
    raise Stale if lock_version.present? && revision&.lock_version != lock_version.to_i
  end

  def new_revision(rule, current)
    rule ||= @account.commercial_rules.create!
    rule.revisions.new(account: @account, number: rule.revisions.maximum(:number).to_i + 1, created_by: @user, source: current&.source || {})
  end

  # Only a complete condition is saved; the form keeps what was typed and shows what is missing.
  def content(kind, name, terms)
    terms = CommercialRules::Terms.new(@account, kind, terms)
    values = terms.to_h
    raise Invalid, terms.errors if terms.errors.any?
    raise Invalid, [{ field: 'name', code: 'required' }] if name.blank?

    { kind: kind, name: name.to_s.squish.truncate(120), terms: values }
  end

  def check!(revision)
    terms = CommercialRules::Terms.new(@account, revision.kind, revision.terms)
    raise Invalid, terms.errors unless terms.valid?
    raise Invalid, [{ field: 'name', code: 'required' }] if revision.name.blank?
  end

  def publishable!(rule, lock_version)
    revision = rule.working
    raise Stale unless revision&.confirmed?

    verify!(revision, lock_version)
    check!(revision)
    revision
  end

  def put_in_force(revision)
    now = Time.current
    revision.commercial_rule.revisions.select(&:published?).each do |old|
      old.update!(status: 'archived', closed_by: @user, closed_at: now)
    end
    revision.update!(status: 'published', published_by: @user, published_at: now)
  end
end
