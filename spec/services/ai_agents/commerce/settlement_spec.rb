require 'rails_helper'
require Rails.root.join('spec/support/commerce_battery')

# Stages C and D of docs/MOTOR_COMERCIAL_IA_BETA_23.md: which value is for the case, and the math.
RSpec.describe AiAgents::Commerce::Settlement do
  fixtures = Rails.root.join('spec/fixtures/ai_agents')
  battery = YAML.load_file(fixtures.join('commerce_beta23.yml'))
  companies = %w[real_evaluation_beta22_round3 real_evaluation_beta22_round4].map { |name| YAML.load_file(fixtures.join("#{name}.yml"))['companies'] }
  companies = companies.reduce(:merge).merge(battery['companies'])

  def settle(company, entry)
    values = AiAgents::Commerce::Values.new(CommerceBattery.sources(company))
    kase = AiAgents::Commerce::Case.new(text: entry['say'].last, said: entry['say'].join("\n"), names: [company['name']])
    requests = AiAgents::Commerce::Contract.calculations(CommerceBattery.calculations(values, entry['lines']))
    described_class.new(requests, values: values, kase: kase, reply: entry['reply'] || 'Fica em {{t1}}.')
  end

  %w[regression new].each do |group|
    describe group do
      battery[group].each do |entry|
        it "#{entry['id']}: #{entry['total'] || entry['refused'] || "asks #{entry['asks']}"}" do
          settlement = settle(companies.fetch(entry['co']), entry)
          quote = settlement.quotes['t1']
          total = entry['total'] || entry['corrected']
          # Refused as asked, and worked out again with the only value that is right.
          expect(quote.instead_of.problems.map(&:reason).join).to include(entry['refused']) if entry['corrected']
          reasons = quote.problems.map(&:reason).join('; ')

          if total
            expect([reasons, quote.total]).to eq(['', total.to_d])
            expect(settlement.reply).not_to include('{')
          else
            expect(reasons).to include(entry['refused'] || entry['asks'])
            expect(settlement.reply).to include('{{t1}}')
            expect(settlement.missing).to(include(entry['asks'])) if entry['asks']
          end
        end
      end
    end
  end
end
