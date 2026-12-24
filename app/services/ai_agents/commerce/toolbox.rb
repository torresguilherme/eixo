# The read-only lookups the model may ask for when what the customer wants did not come with
# the question. Always inside the agent's own account and the knowledge its version uses; it
# takes words, never ids, and changes nothing.
#
#   product, price, stock           the active list of products and services
#   conditions, freight, knowledge  the documents of the agent
class AiAgents::Commerce::Toolbox
  CATALOG = %w[product price stock].freeze
  MAX_PRODUCTS = 5
  MAX_PIECES = 4
  HINTS = { 'freight' => 'frete entrega taxa deslocamento', 'conditions' => 'condição desconto mínimo prazo' }.freeze

  attr_reader :log

  def initialize(agent, values:, sources:)
    @agent = agent
    @values = values
    @sources = sources
    @log = []
  end

  # requests: AiAgents::Commerce::Contract.lookups. Returns the sources found that are new.
  def perform(requests)
    requests.flat_map do |request|
      found = CATALOG.include?(request[:tool]) ? products(request[:query]) : pieces(request)
      fresh = found.reject { |source| known?(source) }
      fresh.each { |source| @values.add(source) }
      @log << { tool: request[:tool], query: AiAgents::Commerce::Evidence.text(request[:query]), found: found.map(&:title).uniq }
      fresh
    end
  end

  private

  def products(query)
    return [] unless @agent.use_catalog?

    AiAgents::CatalogSources.new(@agent.account, query: query).matching(MAX_PRODUCTS)
  end

  def pieces(request)
    query = [request[:query], HINTS[request[:tool]]].compact.join(' ')
    hits = AiAgents::Knowledge::Retriever.new(@agent.account, query: query, limit: MAX_PIECES,
                                                              revision_ids: @agent.knowledge_revision_ids_for_search).call
    AiAgents::DocumentSources.new(hits, after: @sources.keys.filter_map { |id| id[/\AK(\d+)\z/, 1]&.to_i }.max.to_i).perform
  end

  def known?(source)
    @sources.key?(source.id) || (source.origin && @sources.each_value.any? { |other| other.origin == source.origin })
  end
end
