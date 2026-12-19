# Finds the pieces of knowledge that answer the customer's question.
#
# PostgreSQL only: full-text with the portuguese dictionary (radicals, so
# "bolos" finds "bolo"; the search text is stored without accents) plus trigram
# similarity for product codes, names with typos and abbreviations. At most
# `MAX_RESULTS` pieces, in relevance order from each scope, so the prompt never
# carries a whole document.
#
# Only what the agent may use right now is searched: sources that are active,
# not discarded and not expired (turning a source off, deleting it or letting it
# expire takes effect at once, for every version), the revisions the version in
# use pinned, and never a piece under an open conflict — a line whose price
# disagrees with the catalog must not feed an answer on its own.
#
# A spreadsheet row is returned as one closed block with its headers, its sheet
# and its line, so a price can only be quoted for the product of that line. The
# origin of every piece travels with it (document, revision, page, sheet, row).
class AiAgents::Knowledge::Retriever
  MAX_RESULTS = 8
  # Trigram candidates considered after the full-text results.
  TRIGRAM_CANDIDATES = 16

  Hit = Struct.new(:piece, :source, :revision, keyword_init: true) do
    def origin
      location = { page: piece.page, sheet: piece.sheet, row: piece.row_number }.compact
      { source_id: source.id, revision: revision.number, chunk_id: piece.id, location: location }
    end
  end

  # revision_ids: the revisions the version in use pinned (nil = the latest
  # ready revision of each source, for a context without a published version).
  def initialize(account, query:, revision_ids: nil, limit: MAX_RESULTS)
    @account = account
    @query = query.to_s
    @revision_ids = revision_ids
    @limit = limit
  end

  def call
    return [] if normalized_query.blank?

    hits = full_text
    hits += trigram(excluded: hits.map { |hit| hit.piece.id }) if hits.size < @limit
    hits.first(@limit)
  end

  private

  def full_text
    usable.full_text(normalized_query).limit(@limit).map { |chunk| hit(chunk) }
  end

  # Names with typos and short product codes, which full text misses.
  def trigram(excluded:)
    usable.where.not(id: excluded).similar(normalized_query).limit(TRIGRAM_CANDIDATES).map { |chunk| hit(chunk) }
  end

  # Sources the agent may use right now: active, not discarded, not expired,
  # ready; the revision pinned by the version in use (or the latest ready one);
  # and no piece under an open conflict.
  def usable
    scope = AiKnowledgeChunk.joins(ai_knowledge_revision: :ai_knowledge_source)
                            .where(account_id: @account.id)
                            .where(ai_knowledge_sources: { active: true, discarded_at: nil, status: 'ready' })
                            .where(expiry.eq(nil).or(expiry.gt(Time.current)))
                            .where.not(id: open_conflict_chunk_ids)
    revisions = @revision_ids.nil? ? scope.merge(latest_ready_revisions) : scope.where(ai_knowledge_revisions: { id: @revision_ids })
    revisions.preload(ai_knowledge_revision: :ai_knowledge_source)
  end

  def expiry
    AiKnowledgeSource.arel_table[:expires_at]
  end

  # Without a pinned set, each source's latest ready revision answers, so a
  # source replaced by a newer upload never mixes two versions.
  def latest_ready_revisions
    AiKnowledgeRevision.where(account_id: @account.id, status: 'ready')
                       .where(id: AiKnowledgeRevision.select('MAX(id)').where(account_id: @account.id, status: 'ready')
                                                     .group(:ai_knowledge_source_id))
  end

  def open_conflict_chunk_ids
    AiKnowledgeConflict.open.where(account_id: @account.id).where.not(ai_knowledge_chunk_id: nil).select(:ai_knowledge_chunk_id)
  end

  def hit(chunk)
    revision = chunk.ai_knowledge_revision
    Hit.new(piece: chunk, source: revision.ai_knowledge_source, revision: revision)
  end

  # Accents folded and commerce abbreviations expanded, matching the search
  # text written at ingestion.
  def normalized_query
    @normalized_query ||= AiKnowledgeChunk.normalize_for_search(@query)
  end
end
