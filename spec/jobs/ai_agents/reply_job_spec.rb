require 'rails_helper'

RSpec.describe AiAgents::ReplyJob do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:ai_agent, account: account, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }
  let(:message) { create(:message, account: account, inbox: inbox, conversation: conversation, content: 'Qual é o horário?') }
  let(:provider) { FakeAiProvider.new(self) }

  before do
    agent.channels.first.update!(mode: 'suggest')
    AiAgents::Versions.new(agent).start!
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'deepseek', api_key: 'sk-fictional-provider', model: 'deepseek-chat' })
    provider.reply(reply: 'Posso consultar a equipe.')
  end

  it 'generates in the existing job and claims duplicate deliveries only once' do
    expect do
      described_class.perform_now(message.id)
      described_class.perform_now(message.id)
    end.not_to have_enqueued_job(AiAgents::GenerateSuggestionJob)

    suggestion = AiReplySuggestion.find_by!(trigger_message: message)
    expect(suggestion).to have_attributes(status: 'ready', content: 'Posso consultar a equipe.')
    expect(suggestion.ai_agent_run.calls_count).to eq(1)
    expect(AiReplySuggestion.where(conversation: conversation).count).to eq(1)
    expect(conversation.messages.outgoing).to be_empty
  end

  it 'stays quiet while the account is suspended' do
    message
    account.update!(status: :suspended)

    described_class.perform_now(message.id)

    expect(AiAgentRun.where(conversation: conversation)).to be_empty
  end

  it 'resumes a pending manual request without duplicating the existing generation' do
    message
    suggestion = AiAgents::SuggestionRequest.new(conversation).enqueue
    described_class.perform_now(message.id)
    AiAgents::GenerateSuggestionJob.perform_now(suggestion.id)

    expect(suggestion.reload.status).to eq('ready')
    expect(suggestion.ai_agent_run.calls_count).to eq(1)
    expect(AiReplySuggestion.where(conversation: conversation).count).to eq(1)
  end

  it 'leaves a conversation paused before the job starts untouched' do
    AiAccountSetting.update_for!(account, paused_at: Time.current)

    expect { described_class.perform_now(message.id) }.not_to change(AiReplySuggestion, :count)
    expect(conversation.messages.outgoing).to be_empty
  end
end
