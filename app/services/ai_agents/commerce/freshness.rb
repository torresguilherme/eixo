# Right before a message goes: are the prices and conditions behind it still the ones in force?
# The conditions' book and the products stay locked until the message is saved, so a change made at
# the same moment either is seen here or comes after the message.
class AiAgents::Commerce::Freshness
  CODE = AiAgents::Commerce::Order::CODE

  # evidence: AiAgents::Commerce::Evidence.of, as a hash or as read back from the run.
  def initialize(account, evidence)
    @account = account
    @evidence = (evidence || {}).to_h.deep_stringify_keys
  end

  # Yields when everything holds; nil when something changed.
  def hold
    return yield if @evidence['calculations'].blank? && @evidence['prices'].blank? && @evidence['conditions_version'].blank?

    CommercialRules::Book.hold(@account) do
      @account.catalog_products.where(id: product_ids).order(:id).lock('FOR SHARE').load
      current? ? yield : nil
    end
  end

  private

  def current?
    same_version? && prices.all? { |code, price| price_of(code) == price.to_d } && calculations.all? { |entry| same?(entry) }
  end

  def same_version?
    CommercialRules::Book.new(@account).version == @evidence['conditions_version'].to_i
  end

  def prices
    @evidence['prices'].to_h
  end

  def calculations
    Array(@evidence['calculations'])
  end

  def product_ids
    prices.keys.map { |code| code[CODE, 1].to_i } | calculations.flat_map { |entry| entry.dig('request', 'items').pluck('product_id') }
  end

  def price_of(code)
    product_id, variant_id = code.match(CODE).captures
    product = @account.catalog_products.find_by(id: product_id, active: true)
    (variant_id ? product&.catalog_product_variants&.active&.find_by(id: variant_id) : product)&.price&.to_d
  end

  # Worked out again with the same request: a validity that ended last night also shows.
  def same?(entry)
    situation = CommercialRules::Request.new(@account, entry['request']).situation
    CommercialRules::Engine.new(CommercialRules::Book.new(@account), situation).quote.fingerprint == entry['fingerprint']
  rescue CommercialRules::Request::Invalid
    false
  end
end
