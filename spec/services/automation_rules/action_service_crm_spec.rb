require 'rails_helper'

RSpec.describe AutomationRules::ActionService do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:inbox) { create(:inbox, account: account, name: 'WhatsApp Clínica') }
  let(:contact) { create(:contact, account: account, name: 'Maria Lima') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, assignee: agent) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, pipeline: pipeline) }

  before { account.enable_features!('crm_pipeline') }

  def run(*actions)
    rule = create(:automation_rule, account: account, event_name: 'conversation_created', actions: actions)
    described_class.new(rule, account, conversation).perform
  end

  describe 'create_deal' do
    it 'creates a lead for the contact in the chosen stage and links the conversation' do
      run({ 'action_name' => 'create_deal', 'action_params' => [stage.id] })

      deal = account.deals.last
      expect(deal).to have_attributes(name: 'Maria Lima', pipeline_stage: stage, contact: contact, assignee: agent,
                                      source: 'WhatsApp Clínica')
      expect(deal.conversations).to contain_exactly(conversation)
    end

    it 'reuses the open deal the contact already has in that pipeline' do
      existing = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, contact: contact)

      expect { run({ 'action_name' => 'create_deal', 'action_params' => [stage.id] }) }.not_to change(Deal, :count)
      expect(existing.conversations).to contain_exactly(conversation)
    end

    it 'does nothing for a stage of another account or with CRM switched off' do
      run({ 'action_name' => 'create_deal', 'action_params' => [create(:pipeline_stage).id] })
      account.disable_features!('crm_pipeline')
      run({ 'action_name' => 'create_deal', 'action_params' => [stage.id] })

      expect(account.deals).to be_empty
    end
  end

  it 'creates a task for the conversation assignee' do
    run({ 'action_name' => 'create_task', 'action_params' => ['Retornar orçamento'] })

    expect(account.crm_tasks.last).to have_attributes(title: 'Retornar orçamento', conversation: conversation,
                                                      contact: contact, assignee: agent)
  end
end
