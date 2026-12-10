require 'rails_helper'

RSpec.describe 'Incoming message tracking attribution', type: :model do
  let(:account) { create(:account) }
  let(:contact) { create(:contact, account: account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }

  before { account.enable_features!('tracking') }

  it 'attributes the contact from a ZF code embedded in the message' do
    click = create(:tracking_click, account: account, ref: 'ZFAAAAB', source: 'google', medium: 'cpc')

    create(:message, account: account, conversation: conversation, message_type: :incoming,
                     content: 'Olá! Vim do anúncio (cód. ZFAAAAB)')

    expect(click.reload.contact_id).to eq(contact.id)
    expect(TrackingTouchpoint.last.contact_id).to eq(contact.id)
    expect(contact.reload.additional_attributes['origin_source']).to eq('google')
  end

  it 'keeps the first origin when a second message arrives' do
    create(:tracking_click, account: account, ref: 'ZFAAAAB', source: 'google', medium: 'cpc')
    create(:message, account: account, conversation: conversation, message_type: :incoming,
                     content: 'Primeira (cód. ZFAAAAB)')
    contact.update!(additional_attributes: contact.additional_attributes.merge('origin_source' => 'manual'))

    create(:message, account: account, conversation: conversation, message_type: :incoming,
                     content: 'De novo (cód. ZFAAAAB)')

    expect(contact.reload.additional_attributes['origin_source']).to eq('manual')
  end

  it 'does not attribute when the tracking feature is disabled' do
    click = create(:tracking_click, account: account, ref: 'ZFAAAAB')
    account.disable_features!('tracking')

    create(:message, account: account, conversation: conversation, message_type: :incoming,
                     content: 'Olá (cód. ZFAAAAB)')

    expect(click.reload.contact_id).to be_nil
  end
end
