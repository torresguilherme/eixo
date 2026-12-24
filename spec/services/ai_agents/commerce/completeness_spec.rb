require 'rails_helper'
require Rails.root.join('spec/support/commerce_battery')

# What the company charges besides the price of the goods, when the model leaves it out.
RSpec.describe AiAgents::Commerce::Completeness do
  battery = YAML.load_file(Rails.root.join('spec/fixtures/ai_agents/commerce_completeness_beta23.yml'))

  def settle(company, entry)
    values = AiAgents::Commerce::Values.new(CommerceBattery.sources(company))
    kase = AiAgents::Commerce::Case.new(text: entry['say'].last, said: entry['say'].join("\n"), names: [company['name']])
    requests = AiAgents::Commerce::Contract.calculations(CommerceBattery.calculations(values, entry['lines']))
    AiAgents::Commerce::Settlement.new(requests, values: values, kase: kase, reply: entry['reply'])
  end

  def added(quote, entry)
    quote.lines.count(&:added) + quote.lines.first.adjust.size - Array(entry['lines'].first[4]).size
  end

  battery['cases'].each do |entry|
    it "#{entry['id']}: #{entry['total'] || entry['refused'] || "asks #{entry['asks']}"}" do
      settlement = settle(battery['companies'].fetch(entry['co']), entry)
      quote = settlement.quotes['t1']
      reasons = quote.problems.map(&:reason).join('; ')
      next expect(reasons).to include(entry['refused'] || entry['asks']) unless entry['total']

      expect([reasons, quote.total.to_f, added(quote, entry)]).to eq(['', entry['total'].to_f, entry['added']])
      expect(settlement.reply).to include('ainda pode mudar', entry['warns']) if entry['warns']
      expect(settlement.reply).not_to include('ainda pode mudar') if entry['quiet']
    end
  end
end
