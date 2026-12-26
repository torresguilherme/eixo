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

    it 'accepts a file alone, the way the screen sends it, and names the source after it' do
      post base_url, params: { file: uploaded('manual.docx') }, headers: auth

      expect(response).to have_http_status(:created)
      source = ai_agent.knowledge_sources.last
      expect(source).to have_attributes(kind: 'document', name: 'manual.docx')

      patch "#{base_url}/#{source.id}", params: { file: uploaded('novo.docx') }, headers: auth
      expect(response).to have_http_status(:success)
      expect(source.reload).to have_attributes(name: 'manual.docx', status: 'pending')
      expect(source.revisions.count).to eq(2)
    end

    it 'refuses a file type it cannot read, without creating a source' do
      post base_url, params: { file: uploaded('programa.exe') }, headers: auth

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to include(I18n.t('ai_agents.knowledge.failure.unsupported_format'))
      expect(ai_agent.knowledge_sources).to be_empty
    end

    it 'refuses a PDF upload before enqueuing extraction' do
      file = Rack::Test::UploadedFile.new(Rails.root.join('spec/assets/sample.pdf'), 'application/pdf')

      expect do
        post base_url, params: { file: file }, headers: auth
      end.not_to have_enqueued_job(AiAgents::Knowledge::ProcessJob)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('ai_agents.knowledge.failure.pdf_disabled'))
      expect(ai_agent.knowledge_sources).to be_empty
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

      get base_url, headers: auth
      expect(response.parsed_body['payload']).to be_empty
      post "#{base_url}/#{source.id}/reprocess", headers: auth
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'a source left out when the draft was discarded' do
    def listed
      get base_url, headers: auth
      [response.parsed_body['payload'].first['included'], response.parsed_body.dig('meta', 'pending_publish')]
    end

    it 'says so and can be put back into a draft' do
      post base_url, params: { knowledge_source: { kind: 'text', name: 'Politica', text: 'Entrega em 8 km.' } }, headers: auth, as: :json
      expect(listed).to eq([true, true])

      ai_agent.versions.find_by(status: 'draft').destroy!
      expect(listed).to eq([false, false])

      patch "#{base_url}/#{ai_agent.knowledge_sources.last.id}", params: { include: true }, headers: auth, as: :json
      expect(listed).to eq([true, true])
    end
  end

  describe 'reprocess' do
    it 'keeps a previously indexed PDF intact and does not reprocess it' do
      source = ai_agent.knowledge_sources.create!(account: account, name: 'Manual', kind: 'document', status: 'ready')
      revision = source.revisions.create!(account: account, number: 1, status: 'ready')
      File.open(Rails.root.join('spec/assets/sample.pdf')) do |pdf|
        revision.file.attach(io: pdf, filename: 'manual.pdf', content_type: 'application/pdf')
      end

      expect do
        post "#{base_url}/#{source.id}/reprocess", headers: auth
      end.not_to have_enqueued_job(AiAgents::Knowledge::ProcessJob)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(source.reload.status).to eq('ready')
      expect(response.parsed_body['error']).to eq(I18n.t('ai_agents.knowledge.failure.pdf_disabled'))
      expect(source.revisions).to contain_exactly(revision)
    end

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

  describe 'content' do
    it 'returns the extracted pieces with their structure' do
      source, revision = ready_source('Entregamos em Cambuí.')
      revision.chunks.create!(account_id: account.id, kind: 'row', position: 2,
                              search_text: AiKnowledgeChunk.normalize_for_search('Bolo 45'),
                              data: { 'headers' => %w[Produto Preco], 'values' => %w[Bolo 45] })

      get "#{base_url}/#{source.id}/content", headers: auth

      expect(response).to have_http_status(:success)
      chunks = response.parsed_body.dig('payload', 'chunks')
      expect(chunks.map { |chunk| chunk['kind'] }).to contain_exactly('passage', 'row')
      row = chunks.find { |chunk| chunk['kind'] == 'row' }
      expect(row['data']).to eq('headers' => %w[Produto Preco], 'values' => %w[Bolo 45])
    end

    it 'is empty for a source with no current revision' do
      source = ai_agent.knowledge_sources.create!(account: account, name: 'Vazio', kind: 'text', status: 'pending')

      get "#{base_url}/#{source.id}/content", headers: auth

      expect(response).to have_http_status(:success)
      expect(response.parsed_body.dig('payload', 'chunks')).to eq([])
    end
  end

  describe 'conflicts' do
    let(:source) { ready_source('Bolo 45.').first }

    def open_conflict(source, kind: 'price', details: { 'documented' => 45.0 })
      chunk = source.chunks.first
      AiKnowledgeConflict.create!(account: account, ai_knowledge_source: source, ai_knowledge_chunk: chunk,
                                  kind: kind, status: 'open', details: details)
    end

    it 'lists the disagreements of a source' do
      open_conflict(source)

      get "#{base_url}/#{source.id}/conflicts", headers: auth

      expect(response).to have_http_status(:success)
      payload = response.parsed_body['payload']
      expect(payload.size).to eq(1)
      expect(payload.first).to include('kind' => 'price', 'status' => 'open')
      expect(payload.first['chunk']['data']).to include('text' => 'Bolo 45.')
    end

    it 'resolves one so the line may feed an answer again' do
      conflict = open_conflict(source)

      patch "/api/v1/accounts/#{account.id}/ai_agents/#{ai_agent.id}/knowledge_conflicts/#{conflict.id}/resolve",
            params: { status: 'resolved' }, headers: auth, as: :json

      expect(response).to have_http_status(:success)
      expect(conflict.reload.status).to eq('resolved')
    end

    it 'refuses an unknown status' do
      conflict = open_conflict(source)

      patch "/api/v1/accounts/#{account.id}/ai_agents/#{ai_agent.id}/knowledge_conflicts/#{conflict.id}/resolve",
            params: { status: 'maybe' }, headers: auth, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(conflict.reload.status).to eq('open')
    end

    it "never resolves another company's conflict" do
      other_account = create(:account)
      other_agent = create(:ai_agent, account: other_account)
      other_source = other_agent.knowledge_sources.create!(account: other_account, name: 'X', kind: 'text', status: 'ready')
      conflict = AiKnowledgeConflict.create!(account: other_account, ai_knowledge_source: other_source,
                                             kind: 'price', status: 'open', details: {})

      patch "/api/v1/accounts/#{account.id}/ai_agents/#{ai_agent.id}/knowledge_conflicts/#{conflict.id}/resolve",
            params: { status: 'resolved' }, headers: auth, as: :json

      expect(response).to have_http_status(:not_found)
      expect(conflict.reload.status).to eq('open')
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
