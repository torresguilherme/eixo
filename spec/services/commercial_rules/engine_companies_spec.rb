require 'rails_helper'

RSpec.describe CommercialRules::Engine do
  let(:account) { create(:account) }

  def register(company)
    products = company['products'].transform_values do |(name, price)|
      create(:catalog_product, account: account, name: name, price: price, unit: 'un', track_inventory: false)
    end
    rules = company['rules'].to_h do |name, terms|
      scope = { products: products.values_at(*terms['scope']).map(&:id), except: products.values_at(*terms['except']).map(&:id) }
      [name, publish_rule(account, terms['kind'], name, **terms.except('kind', 'scope', 'except').symbolize_keys, scope: scope)]
    end
    [products, rules]
  end

  def quote(example, products, rules)
    items = example['items'].map { |(key, quantity, times)| { product_id: products[key].id, quantity: quantity, times: times } }
    quote_for(account, items: items, options: rules.values_at(*example['options']).map(&:id),
                       answers: (example['answers'] || {}).transform_keys { |name| rules[name].id },
                       **example.slice('city', 'date', 'payment', 'delivery', 'installments').symbolize_keys)
  end

  def outcome(quote, example)
    found = { 'status' => quote.status }
    found['total'] = quote.total.to_d.to_f if example['total']
    found['each'] = (quote.installments[:each].to_d.to_f if quote.installments[:allowed]) if example.key?('each')
    found
  end

  def expected(example)
    { 'status' => example['status'] || 'complete', 'total' => example['total']&.to_f,
      'each' => example['each']&.to_f }.slice('status', *example.keys)
  end

  companies = YAML.load_file(Rails.root.join('spec/fixtures/commercial_rules/companies.yml'))
  companies.each do |key, company|
    it "reaches the independent totals of every request to #{key}" do
      products, rules = register(company)
      cases = company['cases'].reject { |_, example| example['unsupported'] }
      results = cases.transform_values { |example| outcome(quote(example, products, rules), example) }

      expect(results).to eq(cases.transform_values { |example| expected(example) })
    end
  end
end
