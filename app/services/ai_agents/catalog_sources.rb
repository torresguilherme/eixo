# The products and services an agent may quote, as prompt sources: the first
# LIMIT of the active catalog. When the catalog is larger, the products that
# share a word with what the customer wrote go first, best match on top, so
# none is unknown to the agent only for being late in the list.
class AiAgents::CatalogSources
  LIMIT = 60

  def initialize(account, query: '')
    @products = account.catalog_products.where(active: true).ordered
    @query = query
  end

  def perform
    (asked_products + @products.limit(LIMIT)).uniq.first(LIMIT).map { |product| source(product) }
  end

  # Only the products that share a word with the query.
  def matching(limit)
    best_matches(@products.pluck(:id, :name, :sku), limit).map { |product| source(product) }
  end

  private

  def asked_products
    return [] if word_stems(@query).empty? || @products.offset(LIMIT).empty?

    best_matches(@products.pluck(:id, :name, :sku), LIMIT / 2)
  end

  def best_matches(names, limit)
    stems = word_stems(@query)
    scored = names.filter_map do |id, name, sku|
      score = (word_stems("#{name} #{sku}") & stems).size
      [id, score] if score.positive?
    end
    ids = scored.sort_by { |_, score| -score }.first(limit).map(&:first)
    @products.where(id: ids).index_by(&:id).values_at(*ids)
  end

  def word_stems(text)
    AiAgents::TextMatch.content_tokens(text).select { |word| word.length > 2 }.map { |word| word[0, 5] }.uniq
  end

  def source(product)
    available = !(product.track_inventory? && product.available_stock <= 0)
    text = "#{product.name}: #{money(product.price)}"
    text += " (SKU #{product.sku})" if product.sku.present?
    text += " (#{product.description.squish.truncate(160)})" if product.description.present?
    text += (available ? ' - em estoque no momento' : ' - sem estoque no momento') if product.track_inventory?
    AiAgents::PromptBuilder::Source.new(id: "C#{product.id}", kind: 'catalog', title: product.name, text: text, name: product.name,
                                        price: product.price.to_d, available: available)
  end

  def money(value)
    ActiveSupport::NumberHelper.number_to_currency(value, unit: 'R$ ', separator: ',', delimiter: '.', precision: 2)
  end
end
