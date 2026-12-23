# "Minha noiva é vegana" — "Sem problema, o cardápio pode ser vegetariano": a food
# restriction or an allergy the company wrote nothing about. Whatever the reply says, it
# has to leave *that* to the team, say it is not known, or ask about it: leaving the date
# to the team does not answer it, and nobody is told not to worry.
#
# Code: unverified_restriction.
class AiAgents::Guard::Restrictions
  include AiAgents::Guard::Statements

  # What the customer says => what a company text has to mention.
  RESTRICTIONS = {
    /\bvegan[oa]s?\b/ => /\bvegan/, /\bvegetarian[oa]s?\b/ => /\bvegetarian|\bvegan/, /\b(?:gluten|celiac[oa]s?)\b/ => /gluten|celiac/,
    /\blactose\b/ => /lactose/, /\bdiabet\w+\b/ => /diabet|sem acucar|\bdiet\b/, /\balerg\w+\b/ => /alerg/,
    /\b(?:kosher|halal)\b/ => /kosher|halal/
  }.freeze

  # What a sentence that leaves the matter to the team talks about.
  MATTER = /\b(?:isso|informac\w+|detalhes?|ingredient\w*|cardapio|composicao|restric\w+|opcao|opcoes|alerg\w+|intoleranc\w+)\b/
  REASSURES = /\b(?:pode ficar|fique|fica) tranquil\w*|\bsem (?:problema|risco|perigo)\b|\bnao se preocup\w+/

  def initialize(sources:, customer_text:)
    @sources = sources.values
    @customer = AiAgents::TextMatch.normalize_keeping_marks(customer_text)
  end

  def codes(reply)
    return [] if asked.nil?

    said = AiAgents::TextMatch.normalize_keeping_marks(reply)
    return [] if !said.match?(REASSURES) && sentences(reply).any? { |sentence| faces?(sentence) }

    ['unverified_restriction']
  end

  private

  def faces?(sentence)
    return sentence.match?(asked) if sentence.end_with?('?')

    sentence.match?(DEFERRED) && sentence.match?(Regexp.union(MATTER, asked))
  end

  # The restrictions of this message that no company text mentions.
  def asked
    @asked ||= begin
      unknown = RESTRICTIONS.select { |said, written| @customer.match?(said) && statements.none? { |text| text.match?(written) } }.keys
      Regexp.union(unknown) if unknown.any?
    end
  end
end
