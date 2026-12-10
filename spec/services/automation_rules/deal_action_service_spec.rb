require 'rails_helper'

RSpec.describe AutomationRules::DealActionService do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, pipeline: pipeline, position: 0) }
  let(:next_stage) { create(:pipeline_stage, pipeline: pipeline, position: 1) }
  let(:contact) { create(:contact, account: account) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, contact: contact, assignee: agent) }

  def run(*actions)
    rule = build(:automation_rule, account: account, event_name: 'deal_created', actions: actions)
    described_class.new(rule, deal).perform
  end

  it 'creates a task for the deal owner, due tomorrow' do
    freeze_time do
      run({ 'action_name' => 'create_task', 'action_params' => ['Enviar orçamento'] })

      task = account.crm_tasks.last
      expect(task).to have_attributes(title: 'Enviar orçamento', deal: deal, contact: contact, assignee: agent,
                                      due_at: 1.day.from_now)
    end
  end

  it 'assigns the deal and labels its contact' do
    other = create(:user, account: account)
    run({ 'action_name' => 'assign_agent', 'action_params' => [other.id] },
        { 'action_name' => 'add_label', 'action_params' => ['lead-quente'] })

    expect(deal.reload.assignee).to eq(other)
    expect(contact.reload.label_list).to include('lead-quente')
  end

  it 'moves an open deal without re-triggering deal rules' do
    run({ 'action_name' => 'move_deal_stage', 'action_params' => [next_stage.id] })

    expect(deal.reload.pipeline_stage).to eq(next_stage)
    expect(deal.deal_stage_changes.last.changed_by).to be_nil
  end

  it 'leaves deals of another pipeline where they are' do
    other_stage = create(:pipeline_stage, pipeline: create(:pipeline, account: account), position: 0)
    allow(ChatwootExceptionTracker).to receive(:new).and_call_original

    run({ 'action_name' => 'move_deal_stage', 'action_params' => [other_stage.id] })

    expect(deal.reload.pipeline_stage).to eq(stage)
    expect(ChatwootExceptionTracker).not_to have_received(:new)
  end

  it 'writes to the most recent conversation linked to the deal' do
    conversation = create(:conversation, account: account, contact: contact)
    deal.deal_conversations.create!(account: account, conversation: conversation)

    run({ 'action_name' => 'send_message', 'action_params' => ['Olá! Recebemos seu pedido.'] })

    expect(conversation.messages.last).to have_attributes(content: 'Olá! Recebemos seu pedido.', private: false)
  end

  it 'skips messages when the deal has no conversation, and keeps running other actions' do
    expect do
      run({ 'action_name' => 'send_message', 'action_params' => ['Olá'] },
          { 'action_name' => 'create_task', 'action_params' => ['Ligar'] })
    end.to change(CrmTask, :count).by(1).and not_change(Message, :count)
  end

  it 'posts the deal to a webhook' do
    allow(WebhookJob).to receive(:perform_later)
    run({ 'action_name' => 'send_webhook_event', 'action_params' => ['https://example.com/hook'] })

    expect(WebhookJob).to have_received(:perform_later)
      .with('https://example.com/hook', hash_including(id: deal.id, event: 'automation_event.deal_created'))
  end
end
