require 'rails_helper'

RSpec.describe 'Credentials in the inbox API', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:headers) { admin.create_new_auth_token }

  def path(inbox) = "/api/v1/accounts/#{account.id}/inboxes/#{inbox.id}"

  context 'with an official WhatsApp channel' do
    let(:config) do
      { 'api_key' => 'EAAG-token-ficticio-0001', 'app_secret' => 'segredo-do-app', 'phone_number_id' => '1', 'business_account_id' => '2',
        'source' => 'embedded_signup', 'webhook_verify_token' => 'copiar-na-meta' }
    end
    let(:channel) do
      create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false)
        .tap { |record| record.update_columns(provider_config: config) } # rubocop:disable Rails/SkipsModelValidations
    end

    before do
      stub_request(:any, /graph.facebook.com/)
        .to_return(status: 200, body: { data: [{ id: '1' }] }.to_json, headers: { 'Content-Type' => 'application/json' })
    end

    it 'shows a mask and still the token the person copies into Meta' do
      get path(channel.inbox), headers: headers
      expect(response.body).not_to include('EAAG-token', 'segredo-do-app')
      expect(response.parsed_body['provider_config']).to include('api_key' => '••••••••0001', 'webhook_verify_token' => 'copiar-na-meta')
    end

    it 'keeps the stored credentials when the form sends the mask back' do
      get path(channel.inbox), headers: headers
      sent = response.parsed_body['provider_config'].merge('missed_call_message' => 'Oi')
      patch path(channel.inbox), params: { channel: { provider_config: sent } }, headers: headers, as: :json
      expect(response.parsed_body['message']).to be_nil
      expect(channel.reload.provider_config).to include(config.merge('missed_call_message' => 'Oi'))
    end

    it 'replaces only the credential that was typed' do
      sent = config.merge('api_key' => 'EAAG-token-novo', 'app_secret' => '••••••••')
      patch path(channel.inbox), params: { channel: { provider_config: sent } }, headers: headers, as: :json
      expect(channel.reload.provider_config).to include('api_key' => 'EAAG-token-novo', 'app_secret' => 'segredo-do-app')
    end
  end

  context 'with an email channel' do
    let(:channel) do
      create(:channel_email, account: account, imap_address: 'imap.example.com', imap_login: 'a@example.com', imap_port: 993,
                             imap_password: 'senha-ficticia', smtp_password: 'outra-senha')
    end
    let(:inbox) { create(:inbox, account: account, channel: channel) }

    it 'does not return the passwords' do
      get path(inbox), headers: headers
      expect(response.body).not_to include('senha-ficticia', 'outra-senha')
    end

    it 'keeps the password with the mask, and refuses to send it to another server' do
      patch path(inbox), params: { channel: { imap_password: '••••••••', imap_address: 'imap.example.com' } }, headers: headers, as: :json
      expect(channel.reload.imap_password).to eq('senha-ficticia')

      patch path(inbox), params: { channel: { imap_password: '••••••••', imap_address: 'coletor.example.net' } }, headers: headers, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
      expect(channel.reload.imap_address).to eq('imap.example.com')
    end
  end

  it 'does not return the Twilio token' do
    channel = create(:channel_twilio_sms, account: account, medium: :whatsapp, auth_token: 'token-ficticio-da-twilio')
    get path(channel.inbox), headers: headers
    expect(response.body).not_to include('token-ficticio-da-twilio')
  end
end
