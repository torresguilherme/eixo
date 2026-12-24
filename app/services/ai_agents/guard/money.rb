# Amounts of money written in Brazilian style: "R$ 1.800,00", "R$1800",
# "1.800 reais", "50,90 reais".
module AiAgents::Guard::Money
  PATTERN = /R\$\s*(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?|\b(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?\s*reais\b/i

  # "Preço: 120,00", as a spreadsheet writes it.
  LABELLED = /\b(?:pre[çc]o|valor)[^:|\n]{0,20}:\s*(\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:[.,]\d{1,2})?)\s*(?=\||\z|\n)/i

  module_function

  def labelled(text)
    text.to_s.scan(LABELLED).flatten.filter_map { |value| parse(value) }
  end

  # [{ amount: BigDecimal, before: text before it, after: text after it }]
  def scan(text)
    found = []
    text.to_s.scan(PATTERN) do
      match = Regexp.last_match
      integer = (match[1] || match[3]).delete('.')
      cents = match[2] || match[4]
      found << { amount: BigDecimal("#{integer}.#{cents || 0}"), before: match.pre_match, after: match.post_match }
    end
    found
  end

  def parse(text)
    value = text.to_s.gsub(/R\$|\s/, '')
    return if value.blank?

    value = value.delete('.').tr(',', '.') if value.include?(',') || value.match?(/\.\d{3}\z/)
    BigDecimal(value)
  rescue ArgumentError
    nil
  end

  # 1234.5 => "R$ 1.234,50"
  def format(amount)
    ActiveSupport::NumberHelper.number_to_currency(amount, unit: 'R$ ', separator: ',', delimiter: '.', precision: 2)
  end

  def same?(left, right)
    left.present? && right.present? && (left.to_d - right.to_d).abs < BigDecimal('0.01')
  end
end
