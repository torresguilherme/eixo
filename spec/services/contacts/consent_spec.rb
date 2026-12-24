require 'rails_helper'

RSpec.describe 'Contact consent' do # rubocop:disable RSpec/DescribeClass
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account, channel: create(:channel_api, account: account)) }
  let(:contact) { create(:contact, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }

  def write(text)
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, sender: contact, content: text)
  end

  def preference(of = contact)
    ContactCommunicationPreference.for(of.reload)
  end

  def record(target, decision)
    Contacts::ConsentRecorder.new(target, decision: decision, source: 'conversation').perform
  end

  it 'records the request, where it came from and tells the team' do
    message = nil
    expect { message = write('Parar!') }.to have_enqueued_job(Conversations::ActivityMessageJob)

    expect(preference).to be_marketing_revoked
    expect(contact.consent_events.last).to have_attributes(decision: 'revoked', purpose: 'marketing', source: 'customer_message',
                                                           message_id: message.id, inbox_id: inbox.id)
  end

  it 'understands accents and leaves ordinary sentences to the team' do
    ['quero cancelar o pedido', 'vou sair agora, já volto', 'não quero receber em casa'].each { |text| write(text) }
    expect(preference).to be_marketing_unknown

    write('Não quero mais receber mensagens')
    expect(preference).to be_marketing_revoked
  end

  it 'does not take the answer to a Salesbot question as an opt-out' do
    allow(AutomationFlowRun).to receive(:asking?).and_return(true)
    write('sair')
    expect(preference).to be_marketing_unknown
  end

  it 'ignores the same words when the company writes them' do
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing, content: 'sair')
    expect(preference).to be_marketing_unknown
  end

  it 'leaving the do-not-contact list does not bring the marketing consent back' do
    %w[granted blocked unblocked].each { |decision| record(contact, decision) }

    expect(preference).to have_attributes(marketing_status: 'revoked', do_not_contact: false)
    expect(contact.consent_events.count).to eq(3)
  end

  it 'never rewrites the history' do
    record(contact, 'granted')
    expect { contact.consent_events.last.update!(note: 'x') }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end

  it 'keeps the refusal and both histories when contacts are merged' do
    other = create(:contact, account: account)
    record(contact, 'granted')
    record(other, 'blocked')
    ContactMergeAction.new(account: account, base_contact: contact, mergee_contact: other).perform

    expect(preference).to have_attributes(marketing_status: 'revoked', do_not_contact: true)
    expect(contact.consent_events.count).to eq(2)
  end

  it 'goes away with the contact' do
    record(contact, 'granted')
    contact.destroy!
    expect(ContactConsentEvent.where(contact_id: contact.id)).to be_empty
  end
end
