# "Incluído" said of a charge and not of what comes with a product: a fee inside a total EIXO
# worked out, or something the company gives.
class AiAgents::Guard::Included
  FEES = 'taxa\w*|frete|coleta|entrega|deslocamento|transporte|matricula'.freeze
  CHARGE = /\b(#{FEES})\b(?: \w+){0,3} (?:nao )?(?:(?:esta|estao|vai|vao|ja) )*inclu(?:id|s)[oa]s?\b/

  # charged: what the calculations of the reply are of, in the words of each line.
  def initialize(charged)
    @charged = AiAgents::TextMatch.stems(Array(charged).join(' '))
  end

  # The text without the "com a taxa incluída" that the calculation proves.
  def without_charges(plain)
    plain.gsub(CHARGE) { |text| as_charged?(text, Regexp.last_match(1)) ? ' ' : text }
  end

  # "O garçom já vai incluso", from "60 pagantes ou mais já levam um garçom sem custo".
  def given?(products, text)
    names = products.map { |product| AiAgents::TextMatch.stems(product.name).first(1) }
    given = text.to_s.split(/[.;\n]/).select { |line| AiAgents::TextMatch.normalize(line).match?(AiAgents::CommercialFacts::FREE) }
    given.any? { |line| names.any? { |name| AiAgents::TextMatch.stems(line).intersect?(name) } }
  end

  private

  # Included when the calculation has it; left out when it does not.
  def as_charged?(text, fee)
    @charged.any? && @charged.intersect?(AiAgents::TextMatch.stems(fee)) != text.match?(/\bnao\b/)
  end
end
