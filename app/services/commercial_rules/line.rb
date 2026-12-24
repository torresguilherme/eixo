# One product of the order as it is charged.
class CommercialRules::Line
  PERIODS = { daily: /\bdiarias?\b/, night: /\bnoites?\b|\bpernoites?\b/, hour: /\bhoras?\b/, session: /\bsess(?:ao|oes)\b/,
              month: /\bmes(?:es)?\b|\bmensa\w+/, day: /\bdias?\b/ }.freeze

  attr_reader :item, :quantity, :base, :unit_price, :price_rule
  attr_accessor :surcharges, :discounts

  def initialize(item, quantity)
    @item = item
    @quantity = quantity
    @surcharges = 0.to_d
    @discounts = 0.to_d
  end

  # amount: when it is not simply price x quantity x times (packages).
  def charge(unit_price, rule: nil, amount: nil)
    @unit_price = unit_price
    @price_rule = rule
    @base = (amount || (unit_price * quantity * times)).round(2)
  end

  # Not sold in this quantity after all.
  def unprice
    @base = nil
  end

  delegate :product, to: :item

  def times
    item.times || 1
  end

  def priced?
    !base.nil?
  end

  def charged
    base + surcharges
  end

  def net
    charged - discounts
  end

  def as_json(*)
    { product_id: product.id, variant_id: item.variant&.id, name: item.name, unit: product.unit, rule_id: price_rule&.id,
      rule_name: price_rule&.name, unit_price: CommercialRules::Ledger.money(unit_price), amount: CommercialRules::Ledger.money(base) }
      .merge(counts).compact
  end

  private

  # asked: what the customer wanted, when a minimum charges for more.
  def counts
    { quantity: plain(quantity), asked: (plain(item.quantity) if quantity != item.quantity), times: (plain(item.times) if item.times),
      period: (period if item.times) }
  end

  # How the company counts it, from the unit in the catalog.
  def period
    [product.unit, product.name].each do |text|
      found = PERIODS.find { |_, pattern| AiAgents::TextMatch.normalize(text).match?(pattern) }
      return found.first if found
    end
    :period
  end

  def plain(number)
    number.to_d == number.to_i ? number.to_i : number.to_d.to_s('F')
  end
end
