require 'rails_helper'

RSpec.describe Webhooks::AccountDelivery do
  let(:webhook) { create(:webhook, account: create(:account), url: 'https://n8n.example.com/hook') }
  let(:payload) { { event: 'contact_created', id: 1 } }

  def fail_with(error)
    allow(SafeFetch).to receive(:fetch).and_raise(error)
  end

  it 'records the failure as a code and clears it on the next success' do
    fail_with(SafeFetch::HttpError.new('404 Not Found'))
    expect(described_class.new(webhook, payload).perform).to eq('http_404')
    expect(webhook.reload.last_delivery_error).to eq('http_404')

    allow(SafeFetch).to receive(:fetch).and_return(nil)
    expect(described_class.new(webhook, payload).perform).to be_nil
    expect(webhook.reload).to have_attributes(last_delivery_error: nil, last_delivery_at: be_present)
  end

  it 'does not write again for each success of a healthy webhook' do
    allow(SafeFetch).to receive(:fetch).and_return(nil)
    described_class.new(webhook, payload).perform
    expect { described_class.new(webhook, payload).perform }.not_to(change { webhook.reload.last_delivery_at })
  end

  it 'names an internal address and an unreachable one without leaking details' do
    fail_with(SafeFetch::UnsafeUrlError.new('10.0.0.5 is private'))
    expect(described_class.new(webhook, payload).perform).to eq('address_not_allowed')
    fail_with(SafeFetch::FetchError.new('Connection refused 10.0.0.5'))
    expect(described_class.new(webhook, payload).perform).to eq('unreachable')
  end

  it 'does not call a mistyped domain a forbidden address' do
    allow(SsrfFilter).to receive(:post).and_raise(SsrfFilter::UnresolvedHostname.new('no such host'))
    expect(described_class.new(webhook, payload).perform).to eq('unreachable')
  end

  it 'tells the administrators from the second failure in a row, once a day' do
    fail_with(SafeFetch::HttpError.new('404 Not Found'))
    notice = have_enqueued_mail(AdministratorNotifications::IntegrationsNotificationMailer, :webhook_failing)

    expect { described_class.new(webhook, payload).perform }.not_to notice
    expect { described_class.new(webhook, payload).perform }.to notice.once
    expect { described_class.new(webhook, payload).perform }.not_to notice
  end

  it 'forgets the outcome when the address changes, and only then' do
    webhook.update!(last_delivery_at: Time.current, last_delivery_error: 'http_404')
    webhook.update!(name: 'Outro nome')
    expect(webhook.last_delivery_error).to eq('http_404')
    webhook.update!(url: 'https://n8n.example.com/novo')
    expect(webhook).to have_attributes(last_delivery_at: nil, last_delivery_error: nil)
  end

  describe WebhookJob do
    def attempts
      calls = 0
      allow(SafeFetch).to receive(:fetch) do
        calls += 1
        raise yield
      end
      perform_enqueued_jobs { described_class.perform_later(webhook.url, payload, :account_webhook, webhook_id: webhook.id) }
      calls
    end

    it 'tries again when the receiver is restarting, and stops' do
      expect(attempts { SafeFetch::HttpError.new('503 Service Unavailable') }).to eq(4)
      expect(webhook.reload.last_delivery_error).to eq('http_503')
    end

    it 'does not repeat an event the receiver may have processed' do
      expect(attempts { SafeFetch::FetchError.new('Net::ReadTimeout') }).to eq(1)
      expect(attempts { SafeFetch::HttpError.new('500 Internal Server Error') }).to eq(1)
    end

    it 'does nothing for a webhook deleted meanwhile' do
      webhook.destroy!
      expect(attempts { SafeFetch::HttpError.new('503') }).to eq(0)
    end
  end
end
