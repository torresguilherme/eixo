require 'rails_helper'

RSpec.describe AutomationFlows::MessageSender do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account, name: 'Alice', email: 'alice@example.com') }
  let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) do
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage,
                  name: 'Aurora', value: 500, custom_attributes: { 'budget' => '9000' })
  end
  let(:flow) { create(:automation_flow, account: account, event_name: 'conversation_created') }
  let(:run) do
    create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation,
                                 deal: deal, variables: { 'orcamento' => '1200' })
  end

  before { account.enable_features!('crm_pipeline') }

  def sender(payload)
    described_class.new(run: run, payload: payload)
  end

  def last_message
    conversation.messages.last
  end

  describe 'dynamic drops' do
    it 'resolves contact, deal and run-variable tokens in the content' do
      sender({ 'content' => 'Hi {{contact.name}}, deal {{deal.name}} for {{var.orcamento}}' }).perform

      expect(last_message.content).to eq('Hi Alice, deal Aurora for 1200')
    end

    it 'reads custom attributes through the custom_attribute scope' do
      contact.update!(custom_attributes: { 'nickname' => 'Al' })

      sender({ 'content' => '{{contact.custom_attribute.nickname}} / {{deal.custom_attribute.budget}}' }).perform

      expect(last_message.content).to eq('Al / 9000')
    end

    it 'renders an unknown token as empty, matching the rest of the product' do
      sender({ 'content' => 'value {{deal.unknown}} stays' }).perform

      expect(last_message.content).to eq('value  stays')
    end

    it 'resolves tokens in interactive item titles' do
      sender({ 'content' => 'Pick', 'content_type' => 'input_select',
               'items' => [{ 'title' => 'For {{contact.name}}', 'value' => 'a' }] }).perform

      expect(last_message.content_attributes['items'].first['title']).to eq('For Alice')
    end
  end
end
