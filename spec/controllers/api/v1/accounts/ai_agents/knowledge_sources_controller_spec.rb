require 'rails_helper'

# Managing the AI agent's knowledge base from the screen: uploading files,
# typing text, turning sources off, replacing a file, deleting and reprocessing.
# Reading runs in the background job, so the request only stages the work.
RSpec.describe 'AI agent knowledge base API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent_user) { create(:user, account: account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:ai_agent) { create(:ai_agent, account: account, inbox: inbox, name: 'Lia') }
  let(:base_url) { "/api/v1/accounts/#{account.id}/ai_agents/#{ai_agent.id}/knowledge_sources" }
  let(:auth) { administrator.create_new_auth_token }

  before do
    AiAgents::Versions.new(ai_agent).start!
    ActiveJob::Base.queue_adapter.enqueued_jobs.clear
  end

  def uploaded(name)
    path = KnowledgeFixtures.path(name, File.binread(KnowledgeFixtures.docx(paragraphs: ['Entregamos em Cambuí.'])))
    Rack::Test::UploadedFile.new(path, 'application/octet-stream', original_filename: name)
  end

  def ready_source(text)
    source = ai_agent.knowledge_sources.create!(account: account, name: 'Notas', kind: 'text', status: 'ready')
    revision = source.revisions.create!(account: account, number: 1, status: 'ready')
    revision.chunks.create!(account_id: account.id, kind: 'passage',
                            search_text: AiKnowledgeChunk.normalize_for_search(text), data: { 'text' => text })
    [source, revision]
  end

  describe 'index' do
    it 'lists the sources of the agent with their status' do
      ready_source('Entregamos em Cambuí.')

      get base_url, headers: auth

      expect(response).to have_http_status(:success)
      payload = response.parsed_body['payload']
      expect(payload.size).to eq(1)
      expect(payload.first).to include('name' => 'Notas', 'status' => 'ready', 'active' => true)
      expect(response.parsed_body.dig('meta', 'limit')).to eq(AiAgents::Knowledge::Limits::MAX_SOURCES_PER_ACCOUNT)
    end
  end

  describe 'create' do
    it 'accepts a file, stages a revision and enqueues the reader' do
      post base_url, params: { knowledge_source: { kind: 'document' }, file: uploaded('manual.docx') }, headers: auth

      expect(response).to have_http_status(:created)
      source = ai_agent.knowledge_sources.last
      expect(source).to have_attributes(kind: 'document', status: 'pending', name: 'manual.docx')
      expect(source.revisions.count).to eq(1)
      expect(source.revisions.first.file).to be_attached
      expect(ActiveJob::Base.queue_adapter.enqueued_jobs.map { |job| job[:job] })
        .to include(AiAgents::Knowledge::ProcessJob)
    end

    it 'accepts typed text with a name' do
      post base_url, params: { knowledge_source: { kind: 'text', name: 'Politica', text: 'Entrega em 8 km.' } },
                     headers: auth, as: :json

      expect(response).to have_http_status(:created)
      expect(ai_agent.knowledge_sources.last).to have_attributes(kind: 'text', name: 'Politica')
    end

    it 'refuses a source without a name for text' do
      post base_url, params: { knowledge_source: { kind: 'text', text: 'Entrega em 8 km.' } }, headers: auth, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(ai_agent.knowledge_sources.count).to eq(0)
    end

    it 'refuses once the file limit is reached' do
      stub_const('AiAgents::Knowledge::Limits::MAX_SOURCES_PER_ACCOUNT', 1)
      ready_source('Entregamos em Cambuí.')

      post base_url, params: { knowledge_source: { kind: 'text', name: 'Outro', text: 'x' } }, headers: auth, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'update' do
    let(:source) { ready_source('Entregamos em Cambuí.').first }

    it 'turns a source off and on' do
      patch "#{base_url}/#{source.id}", params: { knowledge_source: { active: false } }, headers: auth, as: :json
      expect(source.reload.active).to be(false)

      patch "#{base_url}/#{source.id}", params: { knowledge_source: { active: true } }, headers: auth, as: :json
      expect(source.reload.active).to be(true)
    end

    it 'replaces the content with a new file, staged for reading' do
      patch "#{base_url}/#{source.id}", params: { file: uploaded('novo.docx'), knowledge_source: { name: 'Notas' } },
                                        headers: auth

      expect(response).to have_http_status(:success)
      expect(source.reload.revisions.count).to eq(2)
      expect(source.status).to eq('pending')
      expect(ActiveJob::Base.queue_adapter.enqueued_jobs.map { |job| job[:job] })
        .to include(AiAgents::Knowledge::ProcessJob)
    end
  end

  describe 'destroy' do
    it 'soft-deletes the source so it stops answering at once' do
      source = ready_source('Entregamos em Cambuí.').first

      delete "#{base_url}/#{source.id}", headers: auth

      expect(response).to have_http_status(:success)
      expect(source.reload.discarded_at).to be_present
      expect(source.active).to be(false)
    end
  end

  describe 'reprocess' do
    it 'queues a new reading of the stored file' do
      source = ai_agent.knowledge_sources.create!(account: account, name: 'Doc', kind: 'document', status: 'ready')
      revision = source.revisions.create!(account: account, number: 1, status: 'ready')
      revision.file.attach(io: File.open(KnowledgeFixtures.docx(paragraphs: ['x'])), filename: 'doc.docx',
                           content_type: 'application/octet-stream')

      post "#{base_url}/#{source.id}/reprocess", headers: auth, as: :json

      expect(response).to have_http_status(:success)
      expect(source.reload.revisions.count).to eq(2)
      expect(ActiveJob::Base.queue_adapter.enqueued_jobs.map { |job| job[:job] })
        .to include(AiAgents::Knowledge::ProcessJob)
    end

    it 'refuses a source with no stored file' do
      source = ready_source('Entregamos em Cambuí.').first

      post "#{base_url}/#{source.id}/reprocess", headers: auth, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  it "never touches another company's agent" do
    foreign_agent = create(:ai_agent)

    get "/api/v1/accounts/#{account.id}/ai_agents/#{foreign_agent.id}/knowledge_sources", headers: auth
    expect(response).to have_http_status(:not_found)
  end

  it 'is only for administrators' do
    headers = agent_user.create_new_auth_token

    get base_url, headers: headers
    expect(response).to have_http_status(:unauthorized)
  end
end
