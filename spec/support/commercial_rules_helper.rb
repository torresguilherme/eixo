module CommercialRulesHelpers
  # A condition written, confirmed and put in force, as an administrator does on the screen.
  def publish_rule(account, kind, name = kind, **terms)
    desk = CommercialRules::Desk.new(account, nil)
    rule = desk.save(nil, kind: kind, name: name, terms: terms)
    desk.confirm(rule)
    desk.publish([rule])
    rule.reload
  end

  def quote_for(account, **request)
    request[:items] ||= [{ product_id: account.catalog_products.first.id }]
    CommercialRules::Engine.new(CommercialRules::Book.new(account), CommercialRules::Request.new(account, request).situation).quote
  end

  def when_met(field, operator, value, **more)
    { field: field, op: operator, value: value, **more }
  end
end

RSpec.configure { |config| config.include CommercialRulesHelpers }
