# Finds the pieces of knowledge that answer the customer's question.
#
# PostgreSQL only: full-text with the portuguese dictionary (radicals, so
# "bolos" finds "bolo"; the search text is stored without accents) plus trigram
# similarity for product codes, names with typos and abbreviations. At most
# `MAX_RESULTS` pieces, in relevance order from each scope, so the prompt never
# carries a whole document.
#
# A spreadsheet row is returned as one closed block with its headers, its
# sheet and its line, so a price can only be quoted for the product of that
# line. The origin of every piece travels with it (document, revision, page,
# sheet, row) for traceability.
class AiAgents::Knowledge::Retriever
  MAX_RESULTS = 8
  # Trigram candidates considered after the full-text results.
  TRIGRAM_CANDIDATES = 16

  Hit = Struct.new(:piece, :source, :revision, keyword_init: true)

  def initialize(account, query:, limit: MAX_RESULTS)
    @account = account
    @query = query.to_s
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

  # Only sources the agent may use right now: active, not discarded, not
  # expired, ready. Deleting or turning a source off takes effect at once, for
  # every agent version.
  def usable
    expiry = AiKnowledgeSource.arel_table[:expires_at]
    AiKnowledgeChunk.joins(ai_knowledge_revision: :ai_knowledge_source)
                    .where(account_id: @account.id)
                    .where(ai_knowledge_sources: { active: true, discarded_at: nil, status: 'ready' })
                    .where(expiry.eq(nil).or(expiry.gt(Time.current)))
  end

  def hit(chunk)
    Hit.new(piece: chunk, source: chunk.ai_knowledge_source, revision: chunk.ai_knowledge_revision)
  end

  # Accents folded and commerce abbreviations expanded, matching the search
  # text written at ingestion.
  def normalized_query
    @normalized_query ||= AiKnowledgeChunk.normalize_for_search(@query)
  end
end
