require 'rails_helper'

RSpec.describe AiAgents::ExecutionEvidence do
  include ActiveJob::TestHelper

  self.use_transactional_tests = false

  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:ai_agent, account: account, inbox: inbox) }
  let(:reviewer) { create(:user, :administrator, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }
  let(:source) { AiKnowledgeSource.create!(account: account, ai_agent: agent, name: 'Horario ficticio', kind: 'text', status: 'ready') }
  let(:provider) { FakeAiProvider.new(self) }
  let(:message) do
    create(:message, account: account, inbox: inbox, conversation: conversation, sender: conversation.contact, content: 'Qual o horario?')
  end

  before do
    revision = source.revisions.create!(account: account, number: 1, status: 'ready')
    revision.chunks.create!(account: account, kind: 'passage', search_text: 'horario', data: { 'text' => 'A equipe confirma o horario.' })
    versions = AiAgents::Versions.new(agent)
    versions.start!
    AiAgents::Knowledge::Pin.new(agent).add(revision)
    versions.publish!
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'deepseek', api_key: 'sk-test-knowledge', model: 'deepseek-chat' })
    provider.reply(reply: 'Vou consultar o horario com a equipe.')
  end

  # Outside the transactional rollback, destroy! only enqueues the
  # destroy_async of each association. Run those jobs on the spot, removing the
  # dependents while the account still exists, so no rows leak into later specs
  # (the Line service spec, for one, counts every contact).
  after do
    perform_enqueued_jobs(only: ActiveRecord::DestroyAssociationAsyncJob) do
      account.ai_knowledge_sources.destroy_all
      Message.where(account_id: account.id).delete_all
      account.conversations.destroy_all
      account.contacts.destroy_all
      account.inboxes.destroy_all
      account.users.to_a.each(&:destroy!)
      account.destroy!
    end
  end

  def revoke_on_another_connection(attributes)
    source_id = source.id
    Concurrent::Promises.future do
      AiKnowledgeSource.transaction do
        AiKnowledgeSource.lock('FOR UPDATE NOWAIT').find(source_id).update!(attributes)
      end
      :revoked
    rescue ActiveRecord::LockWaitTimeout
      :locked
    end.value!(5)
  end

  def prepared_suggestion
    agent.channels.first.update!(mode: 'suggest')
    message
    suggestion = AiAgents::SuggestionRequest.new(conversation).enqueue
    AiAgents::GenerateSuggestionJob.perform_now(suggestion.id)
    expect(suggestion.reload.status).to eq('ready')
    expect(suggestion.ai_agent_run.evidence.fetch('retrieved_sources')).not_to be_empty
    suggestion
  end

  def intercept_human_message(&)
    allow(Messages::MessageBuilder).to receive(:new).and_wrap_original do |build, *args|
      build.call(*args).tap do |builder|
        allow(builder).to receive(:perform).and_wrap_original(&)
      end
    end
  end

  it 'serializes an automatic reply and deactivation arriving after validation' do
    responder = AiAgents::ConversationResponder.new(message)
    competing = nil
    writer = AiAgents::ConversationWriter.new(conversation, agent)
    allow(responder).to receive(:writer).and_return(writer)
    allow(writer).to receive(:reply).and_wrap_original do |insert, text|
      competing = revoke_on_another_connection(active: false)
      insert.call(text)
    end

    responder.perform

    expect(competing).to eq(:locked)
    expect(conversation.messages.outgoing.where(private: false).count).to eq(1)
    expect(revoke_on_another_connection(active: false)).to eq(:revoked)
  end

  it 'serializes human approval and deletion arriving after validation' do
    suggestion = prepared_suggestion
    review = AiAgents::SuggestionReview.new(suggestion, reviewer)
    competing = nil
    intercept_human_message do |insert|
      competing = revoke_on_another_connection(active: false, discarded_at: Time.current)
      insert.call
    end

    expect(review.approve).to eq(:ok)
    expect(competing).to eq(:locked)
    expect(conversation.messages.outgoing.count).to eq(1)
    expect(revoke_on_another_connection(active: false, discarded_at: Time.current)).to eq(:revoked)
  end

  it 'rolls back the automatic reply when a source expires during persistence' do
    deadline = 1.minute.from_now.change(usec: 0)
    source.update!(expires_at: deadline)
    responder = AiAgents::ConversationResponder.new(message)
    writer = AiAgents::ConversationWriter.new(conversation, agent)
    allow(responder).to receive(:writer).and_return(writer)
    allow(writer).to receive(:reply).and_wrap_original do |insert, text|
      insert.call(text).tap { travel_to(deadline) }
    end

    responder.perform

    expect(conversation.messages.outgoing).to be_empty
    expect(AiAgentRun.find_by!(trigger_message_id: message.id)).to have_attributes(
      status: 'skipped', outcome_reason: 'knowledge_changed', reply_message_id: nil, calls_count: 1
    )
  ensure
    travel_back
  end

  it 'rolls back human approval when a source expires during persistence' do
    deadline = 1.minute.from_now.change(usec: 0)
    source.update!(expires_at: deadline)
    suggestion = prepared_suggestion
    review = AiAgents::SuggestionReview.new(suggestion, reviewer)
    intercept_human_message do |insert|
      insert.call.tap { travel_to(deadline) }
    end

    expect(review.approve).to eq(:conflict)
    expect(conversation.messages.outgoing).to be_empty
    expect(suggestion.reload).to have_attributes(status: 'stale', content: nil)
    expect(suggestion.ai_agent_run.reload.reply_message_id).to be_nil
  ensure
    travel_back
  end
end
