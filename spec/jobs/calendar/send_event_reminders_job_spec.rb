require 'rails_helper'

RSpec.describe Calendar::SendEventRemindersJob, type: :job do
  let(:account) { create(:account) }
  let(:contact) { create(:contact, account: account, email: 'cliente@example.com') }
  let(:now) { Time.current }

  around do |example|
    with_modified_env(SMTP_ADDRESS: 'smtp.example.com') { example.run }
  end

  it 'emails a due reminder and stamps the send' do
    event = create(:calendar_event, account: account, contact: contact,
                                    starts_at: now + 30.minutes, reminder_minutes_before: 60)

    expect do
      described_class.perform_now(now)
    end.to have_enqueued_job(ActionMailer::MailDeliveryJob)

    expect(event.reload.reminder_sent_at).to be_present
  end

  it 'does not email a reminder whose lead time has not arrived' do
    create(:calendar_event, account: account, contact: contact,
                            starts_at: now + 3.hours, reminder_minutes_before: 60)

    expect do
      described_class.perform_now(now)
    end.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
  end

  it 'skips events without a contact email' do
    contact.update!(email: nil)
    create(:calendar_event, account: account, contact: contact,
                            starts_at: now + 30.minutes, reminder_minutes_before: 60)

    expect do
      described_class.perform_now(now)
    end.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
  end

  it 'does not send twice for the same occurrence' do
    event = create(:calendar_event, account: account, contact: contact,
                                    starts_at: now + 30.minutes, reminder_minutes_before: 60)
    event.update!(reminder_sent_at: now)

    expect do
      described_class.perform_now(now)
    end.not_to have_enqueued_job(ActionMailer::MailDeliveryJob)
  end
end
