require 'rails_helper'

RSpec.describe CalendarEventMailer, type: :mailer do
  let(:account) { create(:account, name: 'Aurora Ambientes') }
  let(:contact) { create(:contact, account: account, name: 'Mariana', email: 'mariana@example.com') }
  let(:event) do
    create(:calendar_event, account: account, contact: contact, title: 'Retorno de avaliação',
                            starts_at: Time.zone.parse('2026-12-10 15:30'), ends_at: Time.zone.parse('2026-12-10 16:30'),
                            location: 'Rua A, 100', description: 'Levar medidas', reminder_minutes_before: 60)
  end

  around do |example|
    with_modified_env(SMTP_ADDRESS: 'smtp.example.com') { example.run }
  end

  describe '#reminder' do
    it 'sends to the contact with the event details' do
      mail = described_class.with(account: account).reminder(event)

      expect(mail.to).to eq([contact.email])
      expect(mail.subject).to include('Retorno de avaliação')

      body = (mail.html_part || mail).body.decoded
      expect(body).to include('Retorno de avaliação')
      expect(body).to include('Rua A, 100')
      expect(body).to include('Levar medidas')
    end

    it 'uses the account name as the sender display name' do
      mail = described_class.with(account: account).reminder(event)

      expect(mail[:from].decoded).to include('Aurora Ambientes')
    end

    it 'renders the time in UTC when the account has no reporting timezone' do
      mail = described_class.with(account: account).reminder(event)

      body = (mail.html_part || mail).body.decoded
      expect(body).to include('12/10/2026 15:30')
    end

    it 'renders the time in the account reporting timezone when configured' do
      account.update!(reporting_timezone: 'America/Sao_Paulo')

      mail = described_class.with(account: account).reminder(event)

      body = (mail.html_part || mail).body.decoded
      expect(body).to include('12/10/2026 12:30')
    end
  end
end
