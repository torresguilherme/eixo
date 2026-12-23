require 'rails_helper'

RSpec.describe CrmPipeline::Deals::AiSummaryService do
  let(:account) { create(:account) }
  let(:account_user) { create(:user, :administrator, account: account).account_users.first }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'Implante Ana') }

  before { allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(true) }

  it 'refuses to run without the company OpenAI key' do
    expect { described_class.new(deal: deal, account_user: account_user).perform }.to raise_error(described_class::MissingApiKeyError)
  end

  context 'with the company OpenAI key' do
    before { create(:integrations_hook, :openai, account: account, settings: { api_key: 'sk-company' }) }

    it 'sends the deal and its messages and returns the summary and next step' do
      conversation = create(:conversation, account: account)
      create(:deal_conversation, account: account, deal: deal, conversation: conversation)
      create(:message, account: account, conversation: conversation, message_type: :incoming, content: 'Tem horário sexta?')
      provider = FakeAiProvider.new(self, base: 'https://api.openai.com/v1')
      provider.respond_with({ summary: 'Cliente quer sexta.', next_step: 'Confirmar horário' }.to_json)

      result = described_class.new(deal: deal, account_user: account_user).perform

      expect(result).to eq(summary: 'Cliente quer sexta.', next_step: 'Confirmar horário')
      expect(provider.requests.last['authorization']).to eq('Bearer sk-company')
      expect(provider.last_messages.last['content']).to include('Implante Ana').and(include('Cliente: Tem horário sexta?'))
    end

    it 'leaves out the conversations and payments its reader may not open' do
      seller = create(:user, account: account)
      deal.update!(assignee: create(:user, account: account))
      conversation = create(:conversation, account: account)
      create(:deal_conversation, account: account, deal: deal, conversation: conversation)
      create(:message, account: account, conversation: conversation, message_type: :incoming, content: 'Só para a outra caixa')
      account.enable_features!('pix')
      create(:pix_charge, account: account, deal: deal, amount: 7777, status: :paid)
      provider = FakeAiProvider.new(self, base: 'https://api.openai.com/v1')
      provider.respond_with({ summary: 'ok', next_step: 'ok' }.to_json)

      described_class.new(deal: deal, account_user: seller.account_users.first).perform

      expect(provider.last_messages.last['content']).not_to match(/Só para a outra caixa|7777/)
    end

    it 'wraps model failures' do
      FakeAiProvider.new(self, base: 'https://api.openai.com/v1').timeout
      expect { described_class.new(deal: deal, account_user: account_user).perform }.to raise_error(described_class::SummaryError)
    end
  end
end
