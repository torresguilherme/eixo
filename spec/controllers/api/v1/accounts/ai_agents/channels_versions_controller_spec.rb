require 'rails_helper'

RSpec.describe 'AI agent channels, drafts, versions and pause API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent_user) { create(:user, account: account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:ai_agent) { create(:ai_agent, account: account, inbox: inbox, name: 'Lia') }
  let(:base_url) { "/api/v1/accounts/#{account.id}/ai_agents/#{ai_agent.id}" }
  let(:auth) { administrator.create_new_auth_token }

  before { AiAgents::Versions.new(ai_agent).start! }

  describe 'agents and channels' do
    it 'creates an agent answering in several channels, with its first draft' do
      instagram = create(:inbox, account: account)
      other = create(:inbox, account: account)

      post "/api/v1/accounts/#{account.id}/ai_agents",
           params: { ai_agent: { name: 'Comercial', enabled: true,
                                 channels: [{ inbox_id: instagram.id, mode: 'auto' }, { inbox_id: other.id, mode: 'suggest' }] } },
           headers: auth, as: :json

      expect(response).to have_http_status(:success)
      created = account.ai_agents.find_by(name: 'Comercial')
      expect(created.channels.pluck(:inbox_id, :mode)).to contain_exactly([instagram.id, 'auto'], [other.id, 'suggest'])
      expect(created.versions.pluck(:number, :status)).to eq([[1, 'draft']])
      expect(response.parsed_body.dig('payload', 'channels').size).to eq(2)
    end

    it 'refuses an inbox that already has an agent' do
      other_agent = create(:ai_agent, account: account, inbox: nil)

      post "/api/v1/accounts/#{account.id}/ai_agents/#{other_agent.id}/channels",
           params: { channel: { inbox_id: inbox.id } }, headers: auth, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(inbox.reload.ai_agent_channel.ai_agent).to eq(ai_agent)
    end

    it "refuses another company's inbox and agent" do
      foreign_inbox = create(:inbox)
      foreign_agent = create(:ai_agent)

      post "#{base_url}/channels", params: { channel: { inbox_id: foreign_inbox.id } }, headers: auth, as: :json
      expect(response).to have_http_status(:not_found)

      get "/api/v1/accounts/#{account.id}/ai_agents/#{foreign_agent.id}/draft", headers: auth
      expect(response).to have_http_status(:not_found)
    end

    it 'changes a channel mode at once, without a new version' do
      channel = ai_agent.channels.first

      patch "#{base_url}/channels/#{channel.id}", params: { channel: { mode: 'off', schedule: 'outside_business_hours' } },
                                                  headers: auth, as: :json

      expect(channel.reload).to have_attributes(mode: 'off', schedule: 'outside_business_hours')
      expect(ai_agent.versions.count).to eq(1)
    end
  end

  describe 'draft and publishing' do
    it 'edits the draft without touching the agent in use, then publishes it with a note' do
      patch "#{base_url}/draft", params: { draft: { name: 'Bia', settings: { emoji_mode: 'never' },
                                                    channels: { inbox.id.to_s => { handoff_message: 'Já te passo.' } } } },
                                 headers: auth, as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body.dig('payload', 'changes').pluck('field'))
        .to contain_exactly('name', 'settings.emoji_mode', "channels.#{inbox.id}.handoff_message")
      expect(ai_agent.reload.name).to eq('Lia')

      revision = response.parsed_body.dig('payload', 'revision')
      post "#{base_url}/publish", params: { note: 'Sem emojis', revision: revision }, headers: auth, as: :json

      expect(response).to have_http_status(:success)
      expect(ai_agent.reload).to have_attributes(name: 'Bia', emoji_mode: 'never')
      expect(ai_agent.channels.first.settings).to eq('handoff_message' => 'Já te passo.')
      expect(ai_agent.versions.find_by(status: 'published')).to have_attributes(number: 2, note: 'Sem emojis', published_by: administrator)
    end

    it 'ignores overrides for inboxes that are not channels of the agent' do
      foreign_inbox = create(:inbox)

      patch "#{base_url}/draft", params: { draft: { channels: { foreign_inbox.id.to_s => { handoff_message: 'x' } } } },
                                 headers: auth, as: :json

      expect(ai_agent.versions.find_by(status: 'draft').config['channels']).not_to have_key(foreign_inbox.id.to_s)
    end

    it 'looks for commercial conditions in what was published' do
      revision = AiAgents::Versions.new(ai_agent, user: administrator).edit!('name' => 'Nina').revision

      expect { post "#{base_url}/publish", params: { revision: revision }, headers: auth, as: :json }
        .to have_enqueued_job(CommercialRules::ScanJob).with(account)
    end

    it 'says so when there is nothing to publish' do
      post "#{base_url}/publish", headers: auth, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'lists versions and restores one into the draft only' do
      versions = AiAgents::Versions.new(ai_agent)
      versions.edit!('name' => 'Bia')
      versions.publish!(note: 'Nome')
      first = ai_agent.versions.find_by(number: 1)

      get "#{base_url}/versions", headers: auth
      expect(response.parsed_body['payload'].pluck('number', 'status', 'note')).to eq([[2, 'published', 'Nome'], [1, 'archived', nil]])

      get "#{base_url}/versions/#{ai_agent.versions.find_by(number: 2).id}", headers: auth
      expect(response.parsed_body.dig('payload', 'changes')).to eq([{ 'field' => 'name', 'before' => 'Lia', 'after' => 'Bia' }])

      post "#{base_url}/versions/#{first.id}/restore", headers: auth, as: :json
      expect(response.parsed_body.dig('payload', 'config', 'name')).to eq('Lia')
      expect(ai_agent.reload.name).to eq('Bia')
    end

    it 'rejects settings on the legacy update without touching the pending draft or live configuration' do
      versions = AiAgents::Versions.new(ai_agent)
      versions.edit!('name' => 'Central')

      patch base_url, params: { ai_agent: { name: 'Legacy', enabled: true } }, headers: auth, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(ai_agent.reload.name).to eq('Lia')
      expect(versions.draft.config['name']).to eq('Central')
      expect(versions.published.number).to eq(1)
    end

    it 'rejects publishing or discarding a draft edited after review' do
      versions = AiAgents::Versions.new(ai_agent)
      revision = versions.edit!('name' => 'Reviewed').revision
      travel 1.second do
        versions.edit!('name' => 'New edit')

        post "#{base_url}/publish", params: { revision: revision }, headers: auth, as: :json
        expect(response).to have_http_status(:conflict)
        delete "#{base_url}/draft", params: { revision: revision }, headers: auth, as: :json
        expect(response).to have_http_status(:conflict)
      end

      expect(ai_agent.reload.name).to eq('Lia')
      expect(versions.draft.config['name']).to eq('New edit')
    end
  end

  describe 'company pause' do
    it 'pauses and resumes every agent of the company' do
      patch "/api/v1/accounts/#{account.id}/ai_agent_settings", params: { paused: true }, headers: auth, as: :json

      expect(response.parsed_body['payload']).to include('paused' => true, 'paused_by' => administrator.available_name)
      expect(AiAccountSetting.paused?(account.id)).to be(true)

      get "/api/v1/accounts/#{account.id}/ai_agents", headers: auth
      expect(response.parsed_body.dig('meta', 'paused')).to be(true)

      patch "/api/v1/accounts/#{account.id}/ai_agent_settings", params: { paused: false }, headers: auth, as: :json
      expect(AiAccountSetting.paused?(account.id)).to be(false)
    end
  end

  it 'validates memory retention and changes it without altering the company pause' do
    setting = AiAccountSetting.create!(account: account, paused_at: Time.current, paused_by: administrator)
    settings_url = "/api/v1/accounts/#{account.id}/ai_agent_settings"

    patch settings_url, params: { memory_retention_days: 90 }, headers: auth, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['payload']).to include('memory_retention_days' => 90, 'paused' => true)

    patch settings_url, params: { memory_retention_days: 29 }, headers: auth, as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(setting.reload.memory_retention_days).to eq(90)
    expect(setting).to be_paused
  end

  it 'is only for administrators' do
    headers = agent_user.create_new_auth_token

    get "#{base_url}/draft", headers: headers
    expect(response).to have_http_status(:unauthorized)

    patch "/api/v1/accounts/#{account.id}/ai_agent_settings", params: { paused: true }, headers: headers, as: :json
    expect(response).to have_http_status(:unauthorized)
    expect(AiAccountSetting.paused?(account.id)).to be(false)
  end
end
