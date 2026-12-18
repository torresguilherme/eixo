require 'rails_helper'

RSpec.describe CrmPipeline::Deals::AiSummaryService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'Implante Ana') }

  before { allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(true) }

  it 'refuses to run without the company OpenAI key' do
    expect { described_class.new(deal: deal).perform }.to raise_error(described_class::MissingApiKeyError)
  end

  context 'with the company OpenAI key' do
    before { create(:integrations_hook, :openai, account: account, settings: { api_key: 'sk-company' }) }

    it 'sends the deal and its messages and returns the summary and next step' do
      conversation = create(:conversation, account: account)
      create(:deal_conversation, account: account, deal: deal, conversation: conversation)
      create(:message, account: account, conversation: conversation, message_type: :incoming, content: 'Tem horário sexta?')
      provider = FakeAiProvider.new(self, base: 'https://api.openai.com/v1')
      provider.respond_with({ summary: 'Cliente quer sexta.', next_step: 'Confirmar horário' }.to_json)

      result = described_class.new(deal: deal).perform

      expect(result).to eq(summary: 'Cliente quer sexta.', next_step: 'Confirmar horário')
      expect(provider.requests.last['authorization']).to eq('Bearer sk-company')
      expect(provider.last_messages.last['content']).to include('Implante Ana').and(include('Cliente: Tem horário sexta?'))
    end

    it 'wraps model failures' do
      FakeAiProvider.new(self, base: 'https://api.openai.com/v1').timeout
      expect { described_class.new(deal: deal).perform }.to raise_error(described_class::SummaryError)
    end
  end
end
