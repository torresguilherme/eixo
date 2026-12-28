# frozen_string_literal: true

require 'rails_helper'

RSpec.describe HostedDemo::DeliverNoticeJob do
  let(:demo) do
    account = create(:account, custom_attributes: { hosted_demo: true })
    owner = create(:user, :administrator, account: account)
    HostedDemo.create!(account: account, user: owner, policy_version: 'test-policy', consented_at: Time.current)
  end
  let(:notice) do
    demo.activate!
    demo.notices.find_by!(kind: 'started')
  end
  let(:message) { instance_double(ActionMailer::MessageDelivery) }

  before do
    allow(HostedDemo::Configuration).to receive(:notice_email_enabled?).and_return(true)
  end

  it 'retries a refused connection, then sends once when the relay recovers' do
    allow(HostedDemoMailer).to receive(:with).with(account: demo.account).and_return(HostedDemoMailer)
    allow(HostedDemoMailer).to receive(:lifecycle_notice).with(notice).and_return(message)
    allow(message).to receive(:deliver_now).and_raise(Errno::ECONNREFUSED)

    described_class.perform_now(notice.id)
    expect(notice.reload).to have_attributes(attempts: 1, attempted_at: nil, delivered_at: nil)

    allow(message).to receive(:deliver_now).and_return(Mail::Message.new)
    described_class.perform_now(notice.id)
    described_class.perform_now(notice.id)

    expect(notice.reload.attempts).to eq(2)
    expect(notice.delivered_at).to be_present
    expect(message).to have_received(:deliver_now).twice
  end

  it 'does not send queued notices after the retention deadline' do
    notice_id = notice.id
    allow(HostedDemoMailer).to receive(:with)

    travel_to(demo.reload.retention_ends_at, with_usec: true) do
      expect(HostedDemoNotice.due(Time.current)).not_to include(notice)
      described_class.perform_now(notice_id)
    end

    expect(HostedDemoMailer).not_to have_received(:with)
    expect(notice.reload.attempts).to eq(0)
  end
end
