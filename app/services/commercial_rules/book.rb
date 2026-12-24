# The conditions in force for an account, read once. The agent, the simulator and any other part
# of the CRM get them here, so there is one answer to "what does the company charge?".
class CommercialRules::Book
  Rule = Struct.new(:id, :revision_id, :kind, :name, :terms, :status, keyword_init: true) do
    def scope
      terms['scope'] || {}
    end

    def conditions
      Array(terms['conditions'])
    end

    def covers?(product)
      return false if product.id.in?(Array(scope['except']))
      return true if general?

      product.id.in?(Array(scope['products'])) || product.catalog_category_id.in?(Array(scope['categories']))
    end

    def general?
      Array(scope['products']).empty? && Array(scope['categories']).empty?
    end

    # A condition of the product goes before one of its category, and that before one for everything.
    def closeness(product)
      return 2 if product.id.in?(Array(scope['products']))

      general? ? 0 : 1
    end
  end

  attr_reader :account

  # with_unpublished: also what is confirmed or being written, for the simulator only.
  def initialize(account, with_unpublished: false)
    @account = account
    @with_unpublished = with_unpublished
  end

  def self.rule(revision)
    Rule.new(id: revision.commercial_rule_id, revision_id: revision.id, kind: revision.kind, name: revision.name, terms: revision.terms,
             status: revision.status)
  end

  # Runs the block while no condition can be published for this account.
  def self.hold(account)
    CommercialRuleBook.for(account)
    CommercialRuleBook.lock('FOR SHARE').find_by!(account_id: account.id)
    yield
  end

  def version
    @version ||= CommercialRuleBook.find_by(account_id: account.id)&.version.to_i
  end

  def rules
    @rules ||= revisions.map { |revision| self.class.rule(revision) }
  end

  # Found in a document and never reviewed: they do not count, but a total cannot be called final
  # while one of them may add to it.
  def unreviewed
    @unreviewed ||= account.commercial_rule_revisions.where(status: 'suggested').order(:id).map { |revision| self.class.rule(revision) }
  end

  private

  def revisions
    published = account.commercial_rule_revisions.published.order(:commercial_rule_id).to_a
    return published unless @with_unpublished

    working = account.commercial_rule_revisions.where(status: %w[draft confirmed]).where.not(kind: nil).select { |item| complete?(item) }
    replaced = working.map(&:commercial_rule_id)
    published.reject { |revision| revision.commercial_rule_id.in?(replaced) } + working
  end

  def complete?(revision)
    CommercialRules::Terms.new(account, revision.kind, revision.terms).valid?
  end
end
