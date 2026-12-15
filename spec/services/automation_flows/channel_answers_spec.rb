require 'rails_helper'

# Salesbot questions outside the website widget (WhatsApp, Instagram, Telegram, API): a
# link cannot ride on a reply button, and a button answer comes back as plain text, so the
# sender and the answer capture adapt to that.
RSpec.describe 'Salesbot on messaging channels' do # rubocop:disable RSpec/DescribeClass
  let(:account) { create(:account) }
  let(:channel) { create(:channel_api, account: account) }
  let(:inbox) { channel.inbox }
  let(:contact) { create(:contact, account: account) }
  let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }

  before { account.enable_features!('crm_pipeline') }

  def budget_items
    [{ 'title' => 'Até R$ 1.000', 'value' => 'baixo' },
     { 'title' => 'R$ 1.000 a 5.000', 'value' => 'medio' },
     { 'title' => 'Acima de R$ 5.000 por mês', 'value' => 'alto' }]
  end

  def park(items)
    flow = create(:automation_flow, account: account, event_name: 'conversation_created',
                                    steps_attributes: [{ kind: 'ask', payload: {
                                      'content' => 'Qual o orçamento?', 'content_type' => 'input_select', 'items' => items,
                                      'target' => { 'scope' => 'variable', 'name' => 'orcamento' }
                                    } }])
    run = create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation, deal: nil)
    AutomationFlows::RunService.new(run: run).perform
    run.reload
  end

  def reply(text)
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, content: text)
    AutomationFlows::AnswerService.new(answer: message, conversation: conversation).perform
  end

  describe 'answer capture' do
    it 'stores the value of the button whose title the channel sent back' do
      run = park(budget_items)
      reply('R$ 1.000 a 5.000')

      expect(run.reload.variables['orcamento']).to eq('medio')
    end

    it 'matches a title the channel cut to its length limit' do
      run = park(budget_items)
      reply('Acima de R$ 5.000 ...')

      expect(run.reload.variables['orcamento']).to eq('alto')
    end

    it 'accepts the option number' do
      run = park(budget_items)
      reply('1')

      expect(run.reload.variables['orcamento']).to eq('baixo')
    end

    it 'keeps free text that is not one of the options' do
      run = park(budget_items)
      reply('Ainda não sei')

      expect(run.reload.variables['orcamento']).to eq('Ainda não sei')
    end
  end

  describe 'link buttons' do
    it 'moves links into the text and keeps only the answer buttons' do
      park([{ 'title' => 'Sim', 'value' => 'sim' }, { 'title' => 'Ver catálogo', 'uri' => 'https://example.com/catalogo' }])
      question = conversation.messages.outgoing.last

      expect(question.content).to include('Ver catálogo: https://example.com/catalogo')
      expect(question.content_attributes['items'].pluck('title')).to eq(['Sim'])
    end

    it 'sends a links-only message as plain text' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created',
                                      steps_attributes: [{ kind: 'message', payload: {
                                        'content' => 'Confira', 'content_type' => 'input_select',
                                        'items' => [{ 'title' => 'Site', 'uri' => 'https://example.com' }]
                                      } }])
      run = create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation, deal: nil)
      AutomationFlows::RunService.new(run: run).perform

      message = conversation.messages.outgoing.last
      expect(message.content_type).to eq('text')
      expect(message.content).to eq("Confira\nSite: https://example.com")
    end
  end
end
