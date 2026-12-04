require 'rails_helper'

RSpec.describe ProposalMailer, type: :mailer do
  let(:account) { create(:account, name: 'Aurora Ambientes') }
  let(:contact) { create(:contact, account: account, name: 'Cliente', email: 'cliente@example.com') }
  let(:proposal) { create(:proposal, account: account, contact: contact, title: 'Orçamento A') }

  around do |example|
    # Builds a Mail::Message in the test env without touching a real SMTP server.
    with_modified_env(FRONTEND_URL: 'https://app.example.com', SMTP_ADDRESS: 'smtp.example.com') { example.run }
  end

  describe '#proposal_email' do
    it 'sends to the given address with the PDF attached' do
      mail = described_class.with(account: account).proposal_email(proposal, 'dest@example.com')

      expect(mail.to).to eq(['dest@example.com'])
      expect(mail.subject).to eq(I18n.t('proposals.email.subject', number: proposal.number))
      expect(mail.attachments.map(&:filename)).to include("#{proposal.number}.pdf")
    end

    it 'includes the public link and the default message in the body' do
      mail = described_class.with(account: account).proposal_email(proposal, 'dest@example.com')

      body = (mail.html_part || mail).body.decoded
      expect(body).to include("#{ENV.fetch('FRONTEND_URL')}#{proposal.public_path}")
      expect(body).to include('Orçamento A')
    end

    it 'uses a custom subject and message' do
      mail = described_class.with(account: account).proposal_email(proposal, 'dest@example.com', 'Mensagem personalizada', 'Assunto')

      expect(mail.subject).to eq('Assunto')
      expect((mail.html_part || mail).body.decoded).to include('Mensagem personalizada')
    end

    it 'uses the account name as the sender display name' do
      mail = described_class.with(account: account).proposal_email(proposal, 'dest@example.com')

      expect(mail[:from].decoded).to include('Aurora Ambientes')
    end
  end
end
