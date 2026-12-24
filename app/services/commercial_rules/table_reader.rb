# The same for spreadsheets: one suggestion for the whole table, with its rows. A table of places
# is read as freight; any other goes for review with its rows in sight.
class CommercialRules::TableReader
  PLACE = /\A(?:cidade|bairro|regiao|local|localidade|municipio)/
  COLUMNS = { 'free_from' => /gratis|gratuit|isen/, 'minimum' => /minim/, 'amount' => /frete|taxa|valor|preco|entrega|desloc/ }.freeze
  # A class schedule or a stock list has numbers and no price.
  MONEY = /r\$|frete|taxa|valor|preco|tarifa|mensalidade/
  COUNT = /\b(?:alunos?|turmas?|vagas?|pessoas?|idade|quantidades?|qtde?|estoque|unidades|prazo|dias|horas?|horarios?)\b/
  SAMPLE = 8

  # chunks: the 'row' pieces of one sheet.
  def initialize(account, chunks)
    @account = account
    @chunks = chunks
    @headers = Array(chunks.first.data['headers']).map(&:to_s)
    @rows = chunks.map { |chunk| Array(chunk.data['values']).map(&:to_s) }
  end

  def found(source)
    return unless money? && !catalog?

    kind = 'freight' if places?
    title = kind ? I18n.t('commercial_rules.kinds.freight') : I18n.t('commercial_rules.table')
    CommercialRules::Reader::Found.new(kind: kind, name: "#{title}: #{source['title']}".truncate(120), text: text,
                                       terms: kind ? { 'rows' => rows } : {}, source: source.merge('table' => true))
  end

  private

  def places?
    AiAgents::TextMatch.normalize(@headers.first).match?(PLACE)
  end

  def money?
    @rows.any? { |row| row.each_with_index.drop(1).any? { |cell, index| value(cell) && !counts?(index) } }
  end

  def counts?(index)
    header = AiAgents::TextMatch.normalize(@headers[index])
    header.match?(COUNT) && !header.match?(MONEY)
  end

  # A list of products that are all in the catalog at the same price adds nothing.
  def catalog?
    prices = @account.catalog_products.where(active: true).to_h { |product| [AiAgents::TextMatch.normalize(product.name), product.price] }
    @rows.all? do |row|
      price = prices[AiAgents::TextMatch.normalize(row.first)]
      price && row.drop(1).filter_map { |cell| value(cell) }.all? { |amount| amount.to_d == price }
    end
  end

  def value(cell)
    amount = AiAgents::Guard::Money.parse(cell)
    format('%.2f', amount) if amount && cell.match?(/\A\s*(?:R\$)?\s*[\d.,]+\s*\z/)
  end

  def rows
    columns = @headers.each_with_index.drop(1).filter_map do |header, index|
      field = COLUMNS.find { |_, pattern| AiAgents::TextMatch.normalize(header).match?(pattern) }&.first
      [field, header, index] if field
    end
    @rows.map { |row| freight_row(row, columns.uniq(&:first)) }
  end

  def freight_row(row, columns)
    found = columns.to_h { |field, _, index| [field, value(row[index].to_s)] }.compact
    header = columns.find { |field, _, _| field == 'free_from' }&.second
    found['free_op'] = comparison(header) if found['free_from']
    { 'places' => [row.first.squish] }.merge(found).compact
  end

  # Not written in the header: the person says which one it is.
  def comparison(header)
    plain = AiAgents::TextMatch.normalize(header)
    return 'gt' if plain.include?('acima')

    'gte' if plain.match?(/a partir|ou mais/)
  end

  def text
    lines = [@headers, *@rows.first(SAMPLE)].map { |cells| cells.join(' | ') }
    lines << I18n.t('commercial_rules.more_rows', count: @rows.size - SAMPLE) if @rows.size > SAMPLE
    lines.join("\n")
  end
end
