require 'rails_helper'
require Rails.root.join('spec/support/commerce_battery')

# Requests of a real model that charged the wrong amount or were refused for no reason.
RSpec.describe AiAgents::Commerce::Settlement do
  fixtures = Rails.root.join('spec/fixtures/ai_agents')
  companies = %w[3 4].reduce({}) { |all, round| all.merge(YAML.load_file(fixtures.join("real_evaluation_beta22_round#{round}.yml"))['companies']) }

  def requests(values, calculations)
    asked = calculations.map { |id, lines| { 'id' => id, 'lines' => lines.map { |line| CommerceBattery.requested(values, line) } } }
    AiAgents::Commerce::Contract.calculations(asked)
  end

  def settle(company, entry)
    values = AiAgents::Commerce::Values.new(CommerceBattery.sources(company))
    kase = AiAgents::Commerce::Case.new(text: entry['say'].last, said: entry['say'].join("\n"), names: [company['name']])
    described_class.new(requests(values, entry['calc']), values: values, kase: kase, reply: entry['draft'])
  end

  YAML.load_file(fixtures.join('commerce_real_turns_beta23.yml')).each do |entry|
    it "#{entry['id']}: #{entry['reply'] || entry['refused'] || 'leaves the mark unfilled'}" do
      settlement = settle(companies.fetch(entry['co']), entry)
      reasons = settlement.quotes[entry['in'] || 't1'].problems.map(&:reason).join('; ')
      reply = settlement.reply.tr("\u00a0", ' ').squeeze(' ')

      expect(reasons).to entry['refused'] ? include(entry['refused']) : eq('')
      expect(described_class.unfilled?(reply)).to be(entry['reply'].nil?)
      expect(reply).to include(entry['reply']) if entry['reply']
    end
  end
end
