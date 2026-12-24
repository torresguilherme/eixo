# What the system writes after the model's text: the total it asked for and forgot to show, and
# what a total still depends on, in the company's own words.
class AiAgents::Commerce::Closing
  LONGEST = 220
  # "R: Sim. Toda locação...": the yes answers the question of the FAQ, not the customer's.
  ANSWER = /\A(?:P: .*?\? )?R: |\A(?=(?:sim|n[aã]o)[.,!] )/i
  YES_OR_NO = /\A(?:sim|n[aã]o)[.,!] (?=\S)/i

  # text: of the model, with the totals in it.
  def initialize(text, verified:, marks:, kase:)
    @text = text
    @verified = verified
    @marks = marks
    @foreign = kase.foreign?
  end

  def text
    return if @foreign

    [forgotten, pending].compact.join(' ')
  end

  private

  # "Deixa eu calcular pra você", with the calculation right there.
  def forgotten
    quote = @verified.first
    return if quote.nil? || @verified.many? || quote.recovered || shown?(quote)

    total = AiAgents::Guard::Money.format(quote.total)
    # "Deixa eu te passar o total:"
    return "#{total}." if @text.rstrip.end_with?(':')

    translate(quote.complete? ? 'total' : 'so_far', total: total)
  end

  # The price of one is not what was asked for.
  def shown?(quote)
    written = AiAgents::Guard::Money.scan(@text).pluck(:amount)
    lines = quote.lines.many? ? quote.lines.map(&:total) : []
    [quote.total, *lines].product(written).any? { |part, amount| AiAgents::Guard::Money.same?(part, amount) }
  end

  # "O valor ainda pode mudar: aos domingos há acréscimo de 30%".
  def pending
    said = [@text, forgotten].join(' ')
    amounts = AiAgents::Guard::Money.scan(said).pluck(:amount)
    open = @verified.select { |quote| amounts.any? { |amount| AiAgents::Guard::Money.same?(quote.total, amount) } }
                    .flat_map { |quote| Array(quote.pending) }.uniq
    translate('pending', written: open.map { |value| written(value) }.uniq.first(2).join(' ')) if open.any?
  end

  def written(value)
    text = value.row ? "#{value.subject}, #{value.header}: #{@marks.fill("{{#{value.code}}}")}" : value.line.squish
    text = [value.heading, value.clause].compact.join(': ') if text.length > LONGEST
    text = text.sub(ANSWER, '').sub(YES_OR_NO, '').upcase_first
    text.match?(/[.!?]\z/) ? text : "#{text}."
  end

  # The company's sentences are in Portuguese, and so is the rest.
  def translate(key, **values)
    I18n.t(key, scope: 'ai_agents.commerce', locale: :pt_BR, **values)
  end
end
