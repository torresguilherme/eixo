require 'rails_helper'

# Real threads on real connections: the limit must hold when several workers send at once.
RSpec.describe Outreach::ChannelRules do
  self.use_transactional_tests = false

  let(:channel) do
    create(:channel_whatsapp, provider: 'evolution', phone_number: '+5511900000077', sync_templates: false, validate_provider_config: false,
                              provider_config: { 'connection_state' => 'open' })
  end

  after do
    [OutreachDispatch, InboxOutreachPolicy, Contact, Inbox, Channel::Whatsapp, Account].each(&:delete_all)
  end

  it 'never goes over the daily limit' do
    inbox = channel.inbox
    InboxOutreachPolicy.for(inbox).update!(daily_proactive_limit: 3)
    contacts = create_list(:contact, 6, account: inbox.account)

    results = contacts.map do |contact|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          described_class.new(Inbox.find(inbox.id)).register(contact: contact, proactive: true, origin: 'automation')
        end
      end
    end.map(&:value)

    expect(results.count(:daily_limit)).to eq(3)
    expect(OutreachDispatch.where(inbox_id: inbox.id).count).to eq(3)
  end
end
