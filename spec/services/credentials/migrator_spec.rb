require 'rails_helper'

RSpec.describe Credentials::Migrator do
  let(:migrator) { described_class.new }
  let(:channel) { cloud_channel(create(:account)) }
  let(:config) do
    { 'api_key' => 'segredo-ficticio', 'phone_number_id' => '123', 'webhook_verify_token' => 'verificador', 'source' => 'embedded_signup' }
  end

  def cloud_channel(account)
    create(:channel_whatsapp, provider: 'whatsapp_cloud', account: account, sync_templates: false, validate_provider_config: false)
      .tap { |record| record.update_columns(provider_config: config) } # rubocop:disable Rails/SkipsModelValidations
  end

  def raw(record, column)
    ActiveRecord::Base.connection.select_value("SELECT #{column} FROM #{record.class.table_name} WHERE id = #{record.id}").to_s
  end

  it 'keeps writing plain text until the installation turns the option on' do
    expect(raw(channel, 'provider_config')).to include('segredo-ficticio')
    expect { migrator.seal }.to raise_error(ArgumentError)
  end

  it 'seals the secrets of existing rows, leaves the rest searchable and reads the same values' do
    channel
    with_credential_encryption do
      migrator.seal
      stored = raw(channel, 'provider_config')
      expect(stored).not_to include('segredo-ficticio')
      expect(stored).not_to include('verificador')
      expect(Channel::Whatsapp.where("provider_config ->> 'phone_number_id' = '123'")).to contain_exactly(channel)
      expect(channel.reload.provider_config).to include('api_key' => 'segredo-ficticio', 'webhook_verify_token' => 'verificador')
    end
  end

  it 'goes back to exactly what the previous version stored' do
    before = JSON.parse(raw(channel, 'provider_config'))
    with_credential_encryption do
      migrator.seal
      migrator.unseal
    end
    expect(JSON.parse(raw(channel, 'provider_config'))).to eq(before)
  end

  it 'changes nothing the second time' do
    channel
    with_credential_encryption do
      expect(migrator.seal).to be_positive
      before = raw(channel, 'provider_config')
      expect(migrator.seal).to eq(0)
      expect(raw(channel, 'provider_config')).to eq(before)
    end
  end

  it 'does not touch the channel callbacks or its update time' do
    before = channel.reload.updated_at
    with_credential_encryption { migrator.seal }
    expect(channel.reload.updated_at).to eq(before)
  end

  it 'covers text columns, integration settings and installation secrets' do
    twilio = create(:channel_twilio_sms, api_key_sid: 'SK1', api_key_secret: 'segredo-twilio')
    allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(true)
    hook = create(:integrations_hook, app_id: 'openai', settings: { 'api_key' => 'segredo-hook' }, account: create(:account))
    secret = create(:installation_config, name: 'FACEBOOK_APP_SECRET', value: 'segredo-app')
    public_value = create(:installation_config, name: 'BRAND_TEST', value: 'EIXO')
    with_credential_encryption do
      migrator.seal
      expect([raw(twilio, 'api_key_secret'), raw(hook, 'settings'), raw(secret, 'serialized_value')].join).not_to include('segredo-')
      expect(raw(public_value, 'serialized_value')).to include('EIXO')
      expect(twilio.reload.api_key_secret).to eq('segredo-twilio')
      expect(hook.reload.settings).to include('api_key' => 'segredo-hook')
      expect(InstallationConfig.find(secret.id).value).to eq('segredo-app')
      migrator.unseal
    end
    expect(InstallationConfig.find(secret.id).value).to eq('segredo-app')
    expect(raw(twilio, 'api_key_secret')).to eq('segredo-twilio')
  end

  it 'moves everything to a new key and then no longer needs the old one' do
    channel
    with_credential_encryption(primary_key: 'chave-antiga') { migrator.seal }
    with_credential_encryption(primary_key: %w[chave-antiga chave-nova]) do
      expect(channel.reload.provider_config['api_key']).to eq('segredo-ficticio')
      migrator.rotate
    end
    with_credential_encryption(primary_key: 'chave-nova') { expect(channel.reload.provider_config['api_key']).to eq('segredo-ficticio') }
  end

  it 'reports rows it cannot read, and never hands the sealed text to a provider' do
    channel
    with_credential_encryption(primary_key: 'chave-antiga') { migrator.seal }
    with_credential_encryption(primary_key: 'chave-errada') do
      expect(migrator.status['Channel::Whatsapp.provider_config']).to include(unreadable: 1)
      expect { channel.reload.provider_config }.to raise_error(ActiveRecord::Encryption::Errors::Decryption)
    end
  end

  it 'gives each company its own cipher text for the same credential' do
    other = cloud_channel(create(:account))
    channel
    with_credential_encryption do
      migrator.seal
      sealed = [channel, other].map { |record| JSON.parse(raw(record, 'provider_config'))['api_key'] }
      expect(sealed.uniq.size).to eq(2)
    end
  end

  it 'counts plain and sealed credentials without showing any' do
    channel
    with_credential_encryption do
      expect(migrator.status['Channel::Whatsapp.provider_config']).to eq(sealed: 0, plain: 1, unreadable: 0)
      migrator.seal
      expect(migrator.status['Channel::Whatsapp.provider_config']).to eq(sealed: 1, plain: 0, unreadable: 0)
      expect(migrator.status.to_s).not_to include('segredo')
    end
  end
end
