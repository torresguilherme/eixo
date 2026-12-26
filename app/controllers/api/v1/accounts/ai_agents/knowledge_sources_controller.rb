# The knowledge base of one AI agent: the files and texts the agent may quote.
#
# Only the administrator manages sources here. Uploading a file creates a
# revision and enqueues the reader (AiAgents::Knowledge::ProcessJob): reading is
# slow, so it never happens in the request. The new revision goes into the
# agent's draft and only reaches customers when the draft is published; the
# screen shows that state.
#
# Turning a source off, renaming it, giving it a validity date and deleting it
# take effect at once, for every version — retrieval filters at query time.
class Api::V1::Accounts::AiAgents::KnowledgeSourcesController < Api::V1::Accounts::AiAgents::BaseController
  FILE_TYPES = %w[.docx .xlsx .csv .txt .md].freeze

  before_action :refuse_file_type, only: [:create, :update]
  before_action :fetch_source, only: [:show, :update, :destroy, :reprocess, :content, :conflicts]

  helper_method :pinned_ids

  def index
    @sources = kept_sources.order(id: :desc)
    @pending = sources_pending_publish?
  end

  def show; end

  # What was actually extracted from the source: passages, or whole rows with
  # their columns, so the administrator can see the content the agent may quote.
  def content
    revision = @source.current_revision
    @chunks = revision ? revision.chunks.order(:position, :id) : AiKnowledgeChunk.none
  end

  # The disagreements found while reading this source (price or stock against
  # the catalog). Open ones keep the conflicting line out of the answer.
  def conflicts
    @conflicts = @source.conflicts.order(id: :desc)
  end

  # An upload (file) or typed text (text). A file's real content is checked
  # while reading, in the background; typed text is ready at once.
  def create
    return render_could_not_create_error(I18n.t('ai_agents.knowledge.limit_reached')) if limit_reached?

    @source = build_source
    return render_could_not_create_error(@source.errors.full_messages.join(', ')) unless @source.valid?

    text = params.dig(:knowledge_source, :text).to_s.strip
    text.present? ? store_text(text) : stage_file
    render :show, status: :created
  end

  # Rename, turn on/off, set a validity date. `include` puts back in the draft a source
  # left out when a draft was discarded. A new file replaces the content
  # (a new revision) and goes into the draft, testable in the Laboratory.
  def update
    if params[:file].present?
      replace_file
    elsif ActiveModel::Type::Boolean.new.cast(params[:include])
      pin_revision
    else
      @source.update!(source_params.except(:kind))
    end
    render :show
  end

  # Soft deletion: the content stops answering at once, every version.
  def destroy
    @source.update!(discarded_at: Time.current, active: false)
    head :ok
  end

  # Reads the stored file again (after a failure or a reader fix). Keeps the
  # same revision when it failed; a ready source starts a new one.
  def reprocess
    prior_file = @source.revisions.reorder(number: :desc).first&.file
    return render_could_not_create_error(I18n.t('ai_agents.knowledge.no_file')) unless prior_file&.attached?

    return render_could_not_create_error(I18n.t('ai_agents.knowledge.failure.pdf_disabled')) if pdf_blob?(prior_file.blob)

    revision = nil
    ActiveRecord::Base.transaction do
      revision = @source.revisions.create!(account: Current.account,
                                           number: (@source.revisions.maximum(:number) || 0) + 1, status: 'pending')
      revision.file.attach(prior_file.blob)
    end
    AiAgents::Knowledge::ProcessJob.perform_later(@source.id)
    @source.update!(status: 'pending', failure_reason: nil)
    render :show
  end

  private

  def pdf_blob?(blob)
    blob.content_type == 'application/pdf' || blob.filename.extension.casecmp?('pdf')
  end

  def fetch_source
    @source = kept_sources.find(params[:id])
  end

  def kept_sources
    @ai_agent.knowledge_sources.where(discarded_at: nil)
  end

  # Refused at once by its name; what is really inside is checked while reading.
  def refuse_file_type
    file = params[:file]
    return if file.blank?

    extension = File.extname(file.original_filename).downcase
    if extension == '.pdf' || file.content_type == 'application/pdf'
      return render_could_not_create_error(I18n.t('ai_agents.knowledge.failure.pdf_disabled'))
    end
    return if extension.in?(FILE_TYPES)

    render_could_not_create_error(I18n.t('ai_agents.knowledge.failure.unsupported_format'))
  end

  def source_params
    # A file alone is enough: its own name becomes the name of the source.
    params.fetch(:knowledge_source, {}).permit(:name, :kind, :active, :expires_at).to_h.symbolize_keys
  end

  def build_source
    source = @ai_agent.knowledge_sources.new(source_params)
    source.account = Current.account
    source.name = params.dig(:knowledge_source, :name).presence || params[:file]&.original_filename
    source
  end

  # Typed text needs no reading: it becomes a ready source and revision with one
  # passage at once, and reaches the draft like a file.
  def store_text(text)
    ActiveRecord::Base.transaction do
      @source.update!(kind: 'text', status: 'ready')
      revision = @source.revisions.create!(account: Current.account, number: 1, status: 'ready', byte_size: text.bytesize)
      revision.chunks.create!(account_id: Current.account.id, kind: 'passage', position: 1, data: { 'text' => text },
                              search_text: AiKnowledgeChunk.normalize_for_search(text))
    end
    pin_revision
  end

  # A file is staged with a pending revision; the job reads it and pins it.
  def stage_file
    ActiveRecord::Base.transaction do
      @source.save!
      revision = @source.revisions.create!(account: Current.account, number: 1, status: 'pending')
      attach_file(revision)
      revision.update!(byte_size: revision.file.blob.byte_size) if revision.file.attached?
    end
    AiAgents::Knowledge::ProcessJob.perform_later(@source.id)
  end

  def pin_revision
    revision = @source.revisions.ready.reorder(number: :desc).first
    AiAgents::Knowledge::Pin.new(@ai_agent).add(revision) if revision
  end

  def attach_file(revision)
    revision.file.attach(params[:file]) if params[:file].present?
  end

  # Replacing the content: the new revision is read in the background and the
  # job pins it into the draft, dropping the one it replaces.
  def replace_file
    revision = @source.revisions.create!(account: Current.account,
                                         number: (@source.revisions.maximum(:number) || 0) + 1, status: 'pending')
    revision.file.attach(params[:file])
    revision.update!(byte_size: revision.file.blob.byte_size)
    @source.update!(status: 'pending', failure_reason: nil, **source_params.except(:kind))
    AiAgents::Knowledge::ProcessJob.perform_later(@source.id)
  end

  def limit_reached?
    Current.account.ai_knowledge_sources.where(discarded_at: nil).count >= AiAgents::Knowledge::Limits::MAX_SOURCES_PER_ACCOUNT
  end

  def published_ids
    Array(@ai_agent.knowledge_revision_ids_for_search)
  end

  # What the agent will use: the draft when there is one, else the published version.
  def pinned_ids
    @pinned_ids ||= begin
      draft = AiAgents::Versions.new(@ai_agent).draft
      draft ? Array(draft.config.dig('knowledge', 'revision_ids')) : published_ids
    end
  end

  # Whether publishing the draft would bring something from this list to the customers.
  def sources_pending_publish?
    @sources.filter_map { |source| source.current_revision&.id }.intersect?(pinned_ids - published_ids)
  end
end
