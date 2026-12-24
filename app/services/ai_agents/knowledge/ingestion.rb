# Turns an uploaded file into a knowledge source ready for retrieval. Runs in
# the background job (`AiAgents::Knowledge::ProcessJob`), never during the
# request: reading a document is slow and must not hold a web worker.
#
# It creates a new revision (keeping the old one for history), extracts the
# content with the real-content type check, stores the pieces as chunks — one
# per passage and one whole row per spreadsheet line, each with its origin
# (sheet, row) — and looks for conflicts with the catalog. A source is usable
# by the agent only when status is `ready`; a failure keeps the reason.
class AiAgents::Knowledge::Ingestion
  # Smaller than the whole-file limit: a revision stores its own copy.
  def initialize(source, revision: nil)
    @source = source
    @account = source.account
    @revision = revision || source.revisions.order(number: :desc).first
  end

  # Returns the revision it processed (ready or failed), so the caller can pin
  # a successful one into the agent's draft.
  def perform
    mark_processing
    result = download { |path| extract_at(path) }
    store(result)
    @revision.update!(status: 'ready', failure_reason: nil, page_count: result.extraction.page_count,
                      record_count: result.extraction.record_count, chunk_count: @revision.chunks.count,
                      metadata: @revision.metadata.merge('warnings' => result.extraction.warnings))
    @source.update!(status: 'ready', failure_reason: nil)
    @revision
  rescue AiAgents::Knowledge::UnsupportedFileError => e
    fail_revision(e.code, e.detail)
  rescue StandardError => e
    Rails.logger.error("[AiKnowledge #{@source.id}] extraction failed: #{e.class}: #{e.message}")
    fail_revision('internal_error')
  end

  private

  # Possible fees, discounts and freight go for the company to review (nothing is put in use). The
  # document is ready either way.
  def suggest_conditions
    I18n.with_locale(@account.locale || I18n.default_locale) { CommercialRules::Suggestions.new(@account).from_document(@revision) }
  rescue StandardError => e
    Rails.logger.error("[AiKnowledge #{@source.id}] conditions not read: #{e.class}")
  end

  def mark_processing
    @revision.update!(status: 'processing', failure_reason: nil)
    @source.update!(status: 'processing', failure_reason: nil)
  end

  # Active Storage download to a real file: the readers need a path to seek in
  # (PDF, zip), and the file is removed when the block ends.
  def download
    @revision.file.blob.open do |file|
      yield file.path
    end
  end

  def extract_at(path)
    AiAgents::Knowledge::Extractor.call(file_path: path, filename: @source.name, byte_size: @revision.byte_size)
  end

  def store(result)
    @revision.chunks.destroy_all
    position = 0
    records = result.extraction.records
    records.each { |record| create_row(record, position += 1) }
    result.extraction.passages.each { |passage| create_passage(passage, position += 1) }
    AiAgents::Knowledge::ConflictDetector.new(@source, records).call
    suggest_conditions
  end

  def create_row(record, position)
    data = { 'headers' => record.headers, 'values' => record.cells, 'sheet' => record.sheet, 'row' => record.row_number }
    @revision.chunks.create!(account_id: @account.id, kind: 'row', position: position, data: data,
                             search_text: AiKnowledgeChunk.normalize_for_search(row_text(record)),
                             sheet: record.sheet, row_number: record.row_number)
  end

  def create_passage(passage, position)
    @revision.chunks.create!(account_id: @account.id, kind: 'passage', position: position, data: { 'text' => passage.text },
                             search_text: AiKnowledgeChunk.normalize_for_search(passage.text), page: passage.page)
  end

  def row_text(record)
    record.headers.each_with_index.map { |header, index| "#{header} #{record.cells[index]}".strip }.join(' | ')
  end

  def fail_revision(code, detail = nil)
    @revision.update!(status: 'failed', failure_reason: code)
    @source.update!(status: 'failed', failure_reason: code, metadata: @source.metadata.merge('detail' => detail))
    @revision
  end
end
