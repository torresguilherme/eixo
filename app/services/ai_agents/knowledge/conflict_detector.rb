# Looks for disagreements between what a document says and the catalog, so the
# administrator decides instead of the agent guessing. The catalog prevails for
# price and stock when it is the official source: a conflicting row does not
# feed a price or availability on its own, and the guard hands those questions
# to the team.
#
# Only a row that clearly names a catalog product and carries a price is
# compared. Matching is conservative (normalized name, or the product's sku
# appearing in the row) so a wrong pairing never turns into a silent conflict.
class AiAgents::Knowledge::ConflictDetector
  PRICE_HEADERS = /pre[çc]o|valor|vlr|price/i
  STOCK_HEADERS = /estoque|dispon|qtd|quantidade|saldo/i

  def initialize(source, records)
    @source = source
    @account = source.account
    @records = records
  end

  def call
    return unless @account.catalog_products.exists?

    @records.each do |record|
      product = matching_product(record)
      next if product.nil?

      compare_price(record, product)
      compare_stock(record, product)
    end
  end

  private

  def matching_product(record)
    by_sku(record) || by_name(record)
  end

  def by_sku(record)
    row = row_text(record)
    @account.catalog_products.where(active: true).detect do |product|
      product.sku.present? && row.include?(AiAgents::TextMatch.normalize(product.sku))
    end
  end

  def by_name(record)
    name = record.cells.first
    return if name.blank?

    @account.catalog_products.where(active: true).detect do |product|
      AiAgents::TextMatch.same?(product.name, name) || AiAgents::TextMatch.similarity(product.name, name) >= 0.85
    end
  end

  def compare_price(record, product)
    value = value_for(record, PRICE_HEADERS)
    return if value.blank?

    documented = AiAgents::Guard::Money.parse(value)
    return if documented.nil? || AiAgents::Guard::Money.same?(product.price.to_d, documented)

    open_conflict('price', record, product, documented: documented.to_f, catalog: product.price.to_d.to_f)
  end

  def compare_stock(record, product)
    value = value_for(record, STOCK_HEADERS)
    return if value.blank? || !product.track_inventory?

    documented = value.gsub(/[^\d]/, '').to_i
    return if documented.zero? || documented == product.stock_quantity.to_i

    open_conflict('stock', record, product, documented: documented, catalog: product.stock_quantity.to_i)
  end

  def open_conflict(kind, record, product, details)
    reference = row_reference(record)
    return if @source.conflicts.exists?(kind: kind, catalog_product_id: product.id, details: { 'row' => reference })

    @source.conflicts.create!(account_id: @account.id, kind: kind, catalog_product_id: product.id,
                              details: details.merge('product' => product.name, 'row' => reference,
                                                     'sheet' => record.sheet))
  end

  def value_for(record, pattern)
    record.headers.each_with_index do |header, position|
      return record.cells[position] if header.to_s.match?(pattern)
    end
    nil
  end

  def row_text(record)
    AiAgents::TextMatch.normalize(record.cells.join(' '))
  end

  def row_reference(record)
    [record.sheet, record.row_number].compact.join('#')
  end
end
