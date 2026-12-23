require 'rails_helper'

# Every setting of the agent's screens has to reach the model from the published
# version. How well a real model follows it is not proved here; what the system
# enforces by itself is in conversation_responder_commercial_spec.rb.
RSpec.describe AiAgents::PromptBuilder do
  let(:account) { create(:account, name: 'Elétrica Jatobá', locale: 'pt_BR') }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:ai_agent, account: account, inbox: inbox, name: 'Jota') }

  def prompt_with(settings, columns = {})
    agent.update!(settings: agent.settings.merge(settings.stringify_keys), **columns)
    published = AiAgents::Runtime.build(agent.reload, config: AiAgents::Runtime.snapshot(agent))
    described_class.new(published).perform
  end

  describe 'what the published version tells the model' do
    {
      tone: AiAgents::Rules::TONES, reply_length: AiAgents::Rules::LENGTHS,
      emoji_mode: described_class::EMOJI_LINES, name_timing: AiAgents::Rules::NAME_TIMINGS
    }.each do |setting, texts|
      it "carries only the chosen option of #{setting}" do
        texts.each do |option, text|
          prompt = prompt_with(setting => option)
          expect(prompt).to include(text)
          (texts.values - [text]).each { |other| expect(prompt).not_to include(other) }
        end
      end
    end

    it 'carries each ready-made rule only while it is on' do
      AiAgents::Rules::RULES.each do |key, text|
        expect(prompt_with(rules: [key])).to include(text)
        expect(prompt_with(rules: [])).not_to include(text)
      end
    end

    it 'carries every company field, the questions, the instructions and the name' do
      AiAgent::PROFILE_FIELDS.each { |field| expect(prompt_with(field => "valor de #{field}")).to include("valor de #{field}") }
      expect(prompt_with(faq: [{ question: 'Emitem nota?', answer: 'Sim, sempre.' }])).to include('Emitem nota?', 'Sim, sempre.')
      expect(prompt_with({}, { name: 'Bento', instructions: 'Ofereça a visita.', business_description: 'Desde 1998.' }))
        .to include('Você é Bento', 'Ofereça a visita.', 'Desde 1998.')
    end

    it 'finds a product past the size of the list when the customer names it' do
      stub_const('AiAgents::CatalogSources::LIMIT', 4)
      (1..6).each { |number| create(:catalog_product, account: account, name: "Lâmpada #{number}", price: number) }
      create(:catalog_product, account: account, name: 'Ventilador de teto', price: 129.9)

      expect(described_class.new(agent).perform).not_to include('Ventilador de teto')
      prompt = described_class.new(agent, query: 'vocês têm ventiladores?').perform
      expect(prompt).to include('Ventilador de teto: R$ 129,90')
      expect(prompt.scan('Produto/serviço:').size).to eq(4)
    end
  end
end
