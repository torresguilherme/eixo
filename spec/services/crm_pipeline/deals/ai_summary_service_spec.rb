require 'rails_helper'

RSpec.describe CrmPipeline::Deals::AiSummaryService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'Implante Ana') }
  let(:chat) { instance_double(RubyLLM::Chat, with_instructions: nil, with_schema: nil) }
  let(:context) { instance_double(RubyLLM::Context, chat: chat) }

  before do
    allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(true)
    allow(Llm::Config).to receive(:with_api_key).and_yield(context)
  end

  it 'refuses to run without the company OpenAI key' do
    expect { described_class.new(deal: deal).perform }.to raise_error(described_class::MissingApiKeyError)
  end

  context 'with the company OpenAI key' do
    before { create(:integrations_hook, :openai, account: account, settings: { api_key: 'sk-company' }) }

    it 'sends the deal and its messages and returns the summary and next step' do
      conversation = create(:conversation, account: account)
      create(:deal_conversation, account: account, deal: deal, conversation: conversation)
      create(:message, account: account, conversation: conversation, message_type: :incoming, content: 'Tem horário sexta?')
      allow(chat).to receive(:ask).and_return(
        instance_double(RubyLLM::Message, content: { 'summary' => 'Cliente quer sexta.', 'next_step' => 'Confirmar horário' })
      )

      result = described_class.new(deal: deal).perform

      expect(result).to eq(summary: 'Cliente quer sexta.', next_step: 'Confirmar horário')
      expect(Llm::Config).to have_received(:with_api_key).with('sk-company', api_base: 'https://api.openai.com/v1')
      expect(chat).to have_received(:ask).with(include('Implante Ana').and(include('Cliente: Tem horário sexta?')))
    end

    it 'wraps model failures' do
      allow(chat).to receive(:ask).and_raise(StandardError, 'timeout')
      expect { described_class.new(deal: deal).perform }.to raise_error(described_class::SummaryError)
    end
  end
end
