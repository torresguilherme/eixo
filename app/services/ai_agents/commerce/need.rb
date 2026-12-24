# What a message about money asks for, read from the customer's words alone: whatever the model
# answers, a message that needs a calculation only gets amounts EIXO worked out.
#
#   price       what one thing costs, as the company wrote it: no calculation
#   quantity    several of one thing         items       more than one thing
#   duration    for some days or weeks       condition   a date, a season, an age, a size
#   freight, discount, fee                   correction  something said before changed
class AiAgents::Commerce::Need
  FREIGHT = /\b(?:frete|entreg\w+|deslocamento|transporte|buscar? e (?:levar?|trazer?|entregar?)|leva e traz)\b/
  DISCOUNT = /\b(?:desconto|abat\w+|promoc\w+|mais barato)\b/
  FEE = /\b(?:taxas?|matricula|caucao|sinal|entrada|adicional|acrescimo)\b/
  CORRECTION = /\b(?:na verdade|na real|alias|opa|corrig\w+|me enganei|errei|quer dizer|mudei|pensando bem|melhor (?:fazer|ser)|em vez d\w+)\b/
  TOTAL = /\b(?:total|ao todo|tudo(?! (?:bem|bom|certo|joia|ok|tranquilo))|somando|soma|junt[oa]s?|economi\w+|diferenca|parcel\w+)\b/

  def initialize(values:, kase:)
    @values = values
    @case = kase
  end

  def kinds
    @kinds ||= {
      quantity: counted.any?, items: things.many?, duration: @case.days.to_i > 1, condition: @case.dates.any? || @case.weekdays.any?,
      freight: said?(FREIGHT), discount: said?(DISCOUNT), fee: said?(FEE), correction: said?(CORRECTION)
    }.compact_blank.keys.presence || [:price]
  end

  # A date or a city alone only chooses which price is quoted.
  def calculation?
    kinds.intersect?(%i[quantity duration]) || said?(TOTAL)
  end

  # How many of what the company charges for: "4 cadeiras", "60 pessoas".
  def counted
    @counted ||= @case.counts(@case.text).select { |number, word| number > 1 && word.present? && charged_words.include?(word[0, 5]) }
  end

  private

  def said?(pattern)
    (@plain ||= AiAgents::TextMatch.normalize(@case.text)).match?(pattern)
  end

  # The things named in the message that the company has a price for.
  def things
    asked = AiAgents::TextMatch.stems(@case.text)
    owners = @values.all.select(&:price?).map(&:owner).compact_blank.uniq
    owners.map(&:first).uniq.select { |word| asked.include?(word) }
  end

  def charged_words
    @charged_words ||= @values.all.select(&:price?).flat_map do |value|
      AiAgents::TextMatch.stems([value.name, value.subject, value.clause].join(' '))
    end.uniq
  end
end
