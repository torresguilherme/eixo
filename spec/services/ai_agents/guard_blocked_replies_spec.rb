require 'rails_helper'
require Rails.root.join('spec/support/commerce_battery')

# Stage E: the replies beta.22 stopped by mistake, checked by the whole guard with the totals
# worked out by EIXO, and the same replies with a wrong total.
RSpec.describe AiAgents::Guard do
  fixtures = Rails.root.join('spec/fixtures/ai_agents')
  companies = %w[3 4].map { |round| YAML.load_file(fixtures.join("real_evaluation_beta22_round#{round}.yml"))['companies'] }.reduce(:merge)
  let(:account) { create(:account) }

  def check(entry, company, reply:, calculated: true)
    sources = CommerceBattery.sources(company)
    said = entry['say'].join("\n")
    answer = { reply: reply, claims: CommerceBattery.claims(sources, entry['claims']) }
    parsed = AiAgents::ResponseParser.parse(FakeAiProvider.answer(**answer))
    parsed = settled(parsed, entry, company, sources) if calculated
    guard = described_class.new(sources: sources, rule_lines: [], agent: build(:ai_agent, account: account, name: 'Lia'),
                                facts: AiAgents::Memory::FactSet.new, state: AiAgents::Memory::ConversationState.new,
                                recent_replies: [entry['last_reply']].compact_blank, customer_text: entry['say'].last, said: said)
    [guard.check(parsed), parsed[:settlement]]
  end

  def settled(parsed, entry, company, sources)
    values = AiAgents::Commerce::Values.new(sources)
    kase = AiAgents::Commerce::Case.new(text: entry['say'].last, said: entry['say'].join("\n"), names: [company['name']])
    requests = AiAgents::Commerce::Contract.calculations(CommerceBattery.calculations(values, *entry['calculations']))
    settlement = AiAgents::Commerce::Settlement.new(requests, values: values, kase: kase, reply: parsed[:reply])
    claims = parsed[:claims].map { |claim| claim.merge(value: settlement.fill(claim[:value])) }
    parsed.merge(reply: settlement.reply, claims: claims, settlement: settlement)
  end

  def marked(entry)
    entry['swap'].reduce(entry['reply']) { |text, (amount, mark)| text.gsub(amount, mark) }
  end

  YAML.load_file(fixtures.join('commerce_blocked_beta22.yml')).each do |entry|
    company = companies.fetch(entry['co'])

    it "#{entry['id']}: #{entry['stays'].any? ? 'has the right total' : 'goes'} with the total EIXO worked out" do
      verdict, settlement = check(entry, company, reply: marked(entry))
      worked_out = settlement.quotes.values.map { |quote| [quote.problems.map(&:reason), quote.total.to_f] }
      expect(worked_out).to eq(entry['totals'].map { |total| [[], total] })
      expect(verdict.codes).to match_array(entry['stays'])
    end

    it "#{entry['id']}: is stopped with a total ten reais higher" do
      wrong = entry['swap'].first.first.sub(/[\d.]+/) { |digits| (digits.delete('.').to_i + 10).to_s }
      verdict, = check(entry, company, reply: entry['reply'].gsub(entry['swap'].first.first, wrong))
      expect(verdict.codes).to include('altered_total')
    end
  end
end
