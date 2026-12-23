# Finds the pieces of knowledge that answer the customer's question.
#
# A company whose whole knowledge fits in SMALL_BASE characters gets all of it, best match
# first: with little text, leaving a piece out is the bigger risk. Beyond that, four
# searches are merged by position (reciprocal rank): the words of the question, the words
# documents use for the same thing, the subject of the messages before and the trigrams.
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
  SMALL_BASE = 3000
  SMALL_BASE_PIECES = 24
  # How much each search weighs in the merge, and how fast a lower position loses value.
  WEIGHTS = { direct: 1.0, related: 0.7, context: 0.6, trigram: 0.5 }.freeze
  RANK_OFFSET = 10

  Hit = Struct.new(:piece, :source, :revision, keyword_init: true) do
    def origin
      location = { page: piece.page, sheet: piece.sheet, row: piece.row_number }.compact
      { source_id: source.id, revision: revision.number, chunk_id: piece.id, location: location }
    end
  end

  # revision_ids: the revisions the version in use pinned (nil = the latest
  # ready revision of each source, for a context without a published version).
  # earlier: what the customer wrote before, for questions that leave the subject out.
  # fill: send a small knowledge base whole, and not only what matched.
  def initialize(account, query:, revision_ids: nil, limit: MAX_RESULTS, earlier: '', fill: false) # rubocop:disable Metrics/ParameterLists
    @account = account
    @query = query.to_s
    @fill = fill
    @terms = AiAgents::Knowledge::SearchTerms.new(@query, earlier: earlier)
    @revision_ids = revision_ids
    @limit = limit
  end

  def call
    return [] if normalized_query.blank?

    ranked = merged.first(@limit)
    ranked += rest_of_small_base(ranked) if @fill
    ranked.map { |chunk| hit(chunk) }
  end

  private

  def merged
    scores = Hash.new(0.0)
    chunks = {}
    searches.each do |name, found|
      found.each_with_index do |chunk, position|
        chunks[chunk.id] = chunk
        scores[chunk.id] += WEIGHTS.fetch(name) / (RANK_OFFSET + position)
      end
    end
    chunks.values.sort_by { |chunk| [-scores[chunk.id], chunk.id] }
  end

  def searches
    { direct: full_text(@terms.direct), related: full_text(@terms.related), context: full_text(@terms.context),
      trigram: usable.similar(normalized_query).limit(TRIGRAM_CANDIDATES).to_a }
  end

  def full_text(words)
    words.empty? ? [] : usable.full_text(words.join(' ')).limit(@limit * 2).to_a
  end

  def rest_of_small_base(ranked)
    return [] if usable.limit(SMALL_BASE_PIECES + 1).count > SMALL_BASE_PIECES || usable.sum(size_of_text) > SMALL_BASE

    usable.where.not(id: ranked.map(&:id)).order(:id).to_a
  end

  def size_of_text
    Arel::Nodes::NamedFunction.new('length', [AiKnowledgeChunk.arel_table[:search_text]])
  end

  # Sources the agent may use right now: active, not discarded, not expired,
  # ready; the revision pinned by the version in use (or the latest ready one);
  # and no piece under an open conflict.
  def usable
    scope = AiKnowledgeChunk.joins(ai_knowledge_revision: :ai_knowledge_source)
                            .where(account_id: @account.id)
                            .where(ai_knowledge_sources: { active: true, discarded_at: nil, status: 'ready' })
                            .where(expiry.eq(nil).or(expiry.gt(Time.current)))
                            .without_open_conflicts(@account.id)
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
