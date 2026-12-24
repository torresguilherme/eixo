# Checks that times, durations and percentages in a reply come from the
# company's information (or repeat what the customer said, for times and
# durations), and that every amount of money is the price of the product it
# is written next to. An amount in a clause that names no product may also
# be a fee the model declared from a company text ("..., e a taxa de entrega
# é R$ 10,00"); a catalog price never passes that way, so "a torta custa,
# sim, R$ 65,00" still has to be the torta's price.
class AiAgents::Guard::Grounding
  TIME = /\b([01]?\d|2[0-3])(?:h([0-5]\d)?|:([0-5]\d))(?![\d%])/i
  # "4:30 pm" is what the company wrote as 16h30.
  AFTERNOON = /\b(1[0-2]|0?[1-9])(?::([0-5]\d))?\s?p\.?m\b\.?/i
  DURATION = /\b(\d+)\s*(dias?|horas?|semanas?|meses|m[eê]s|minutos?|anos?)(\s+[úu]teis)?\b/i
  SPELLED = { 'um' => 1, 'uma' => 1, 'dois' => 2, 'duas' => 2, 'tres' => 3, 'quatro' => 4, 'cinco' => 5, 'seis' => 6, 'sete' => 7,
              'oito' => 8, 'nove' => 9, 'dez' => 10, 'quinze' => 15, 'vinte' => 20, 'trinta' => 30 }.freeze
  SPELLED_DURATION = /\b(?:em|ate|dentro de|de|por) (#{SPELLED.keys.join('|')}) (dia|hora|semana|mes|minuto|ano)(?:e?s)?\b/
  DEADLINE = /\b(?:em|at[eé]|dentro de|daqui a|prazo de|demora\w*|leva)\s+\d+\s*(?:dias?|horas?|semanas?)/i
  PERCENT = /(\d+(?:[.,]\d+)?)\s?%/
  PERCENT_WORDS = SPELLED.merge('quarenta' => 40, 'cinquenta' => 50, 'metade' => 50).freeze
  SPELLED_PERCENT = /\b(\d+|#{PERCENT_WORDS.keys.join('|')}) (?:por cento|do valor|do preco)\b/
  # The point of "9.000 BTU" ends no sentence.
  SENTENCE_END = /(?<=[!?\n])|(?<=\.)(?!\d)/

  # talk: what was written before — said (by the customer, so far) and last_reply (the agent's);
  # computed: amounts EIXO worked out itself, and counts: for how many (AiAgents::Commerce::Settlement).
  def initialize(sources:, customer_text:, verified_amounts:, text_amounts: [], talk: {})
    @sources = sources.values
    @source_text = @sources.map(&:text).join("\n")
    @customer_text = customer_text.to_s
    @said = [talk[:said], @customer_text].join("\n")
    @verified_amounts = verified_amounts
    @text_amounts = text_amounts
    @last_reply = talk[:last_reply].to_s
    @computed = Array(talk[:computed])
    @counts = Array(talk[:counts])
  end

  def codes(reply)
    @reply = reply.to_s
    codes = []
    codes << 'unverified_amount' unless amounts_ok?(reply)
    codes << 'unverified_time' unless (times(reply) - times(@source_text) - times(@said) - finishing_times).empty?
    codes << 'unverified_deadline' unless (durations(reply) - durations(@source_text) - customer_durations).empty?
    codes << 'unverified_discount' unless (percents(reply) - percents(@source_text)).empty?
    codes
  end

  # The amounts of a whole reply worked out right, or none.
  def totals(reply)
    @reply = reply.to_s
    amounts_ok?(@reply) ? AiAgents::Guard::Money.scan(@reply).pluck(:amount).uniq : []
  end

  private

  def amounts_ok?(reply)
    found = AiAgents::Guard::Money.scan(reply)
    pending = found.reject { |amount| amount_ok?(amount) }
    pending.empty? || AiAgents::Guard::ShownSteps.new(reply: reply, said: @said, proven: proven(found - pending)).explain?(pending)
  end

  # What a calculation may start from: the amounts of this reply that check out, the list
  # prices of the products it names, and the totals of the last reply that today's prices give.
  def proven(checked)
    (checked.pluck(:amount) + mentions.products(@reply).map(&:price) + written.bases + earlier_totals).compact.uniq
  end

  def earlier_totals
    return [] if @last_reply.blank?

    AiAgents::Guard::Grounding.new(sources: @sources.index_by(&:id), customer_text: @said, verified_amounts: []).totals(@last_reply)
  end

  def amount_ok?(found)
    return true if declared?(@computed, found[:amount])

    clause = found[:before].split(/[.,](?!\d)|[!?\n;]|\be\b/).last.to_s
    return true if last_mentioned(clause).nil? && company_amount?(clause, found)

    product = nearest_product(found[:before], found[:after])
    ok = product ? AiAgents::Guard::Money.same?(product.price, found[:amount]) : declared?(@verified_amounts, found[:amount])
    ok || [:in_table?, :own_words?, :pronoun?, :computed?, :taken_back?].any? { |check| send(check, found) }
  end

  def company_amount?(clause, found)
    declared?(@text_amounts, found[:amount]) || called?(clause, found) || written.written?(found)
  end

  # The price of the product for this quantity or day, from a spreadsheet of the company.
  def in_table?(found)
    written.in_table?(found)
  end

  # "Com casco (R$ 329,00) ou na troca (R$ 124,00)": called by its own word since the last amount.
  def own_words?(found)
    clause = found[:before].split(SENTENCE_END).last.to_s
    since = AiAgents::Guard::Money.scan(clause).last
    since.present? && called?(since[:after], found)
  end

  def written
    @written ||= AiAgents::Guard::WrittenAmounts.new(sources: @sources, reply: @reply, customer_text: @customer_text, said: @said)
  end

  DENIED_BEFORE = /\b(?:nao|antes|em vez de|era|errei|errado)(?: \w+){0,4}\z/
  DENIED_AFTER = /\A(?: ?\w+){0,5} ?(?:estava|esta) (?:errad|desatualizad|incorret)/

  # "O preço é R$ 1.990,00, e não R$ 1.890,00 como eu disse": the amount the agent itself gave
  # before, denied or called wrong right there. Only next to one that checks out.
  def taken_back?(found)
    return false unless declared?(AiAgents::Guard::Money.scan(@last_reply).pluck(:amount), found[:amount])

    before = AiAgents::TextMatch.normalize(found[:before].split(SENTENCE_END).last)
    after = AiAgents::TextMatch.normalize(right_after(found[:after]))
    (before.match?(DENIED_BEFORE) || after.match?(DENIED_AFTER)) &&
      AiAgents::Guard::Money.scan(@reply).any? { |other| other[:amount] != found[:amount] && declared?(@verified_amounts, other[:amount]) }
  end

  def computed?(found)
    @arithmetic ||= arithmetic(@reply, declared: @verified_amounts, earlier: arithmetic(@last_reply, declared: []).totals)
    @arithmetic.redone?(found)
  end

  def arithmetic(reply, **amounts)
    AiAgents::Guard::Arithmetic.new(mentions: mentions, reply: reply, said: @said, source_text: @source_text,
                                    amounts: amounts.merge(fees: @text_amounts | written.bases))
  end

  # "O Pro vai até 1.000 notas (o Essencial, até 100). Ele sai por R$ 149,90": the pronoun may
  # stand for any product of the sentence before, when the price cited is one of theirs.
  def pronoun?(found)
    *earlier, sentence = found[:before].split(SENTENCE_END)
    return false unless sentence.to_s.match?(/\A\s*(?:el[ea]|ess[ea]|est[ea])\b/i) && last_mentioned(sentence).nil?
    return false unless declared?(@verified_amounts, found[:amount])

    named = mentions.products(earlier.last.to_s) | mentions.by_own_word(earlier.last.to_s)
    named.any? { |product| AiAgents::Guard::Money.same?(product.price, found[:amount]) }
  end

  # "O Pro sai por R$ 149,90": one product, called by something only it has, in the
  # clause of the amount or else in its sentence so far.
  def called?(clause, found)
    products = mentions.by_own_word(clause).presence || mentions.by_own_word(found[:before].split(SENTENCE_END).last.to_s)
    products.one? && AiAgents::Guard::Money.same?(products.first.price, found[:amount])
  end

  def declared?(amounts, value)
    amounts.any? { |amount| AiAgents::Guard::Money.same?(amount, value) }
  end

  # The product named closest before the amount in its own sentence, else the
  # first one named right after it in that sentence ("R$ 65,00 é do bolo de
  # cenoura"), else the last one named in the previous sentence. Between names
  # that overlap ("bolo de chocolate" inside "bolo de chocolate com morango"),
  # the longer, more specific one wins.
  def nearest_product(before, after)
    sentences = before.split(SENTENCE_END)
    last_mentioned(sentences.last.to_s) || first_mentioned(right_after(after)) ||
      last_mentioned(sentences.last(2).join)
  end

  # Up to the next amount: in "R$ 1.790,00 e a instalação, R$ 450,00" the installation has
  # its own price.
  def right_after(after)
    rest = after.split(SENTENCE_END).first.to_s
    AiAgents::Guard::Money.scan(rest).any? ? '' : rest
  end

  def last_mentioned(text)
    mentions.last(text)
  end

  def first_mentioned(text)
    mentions.first(text)
  end

  def mentions
    @mentions ||= AiAgents::Guard::Mentions.new(catalog)
  end

  def catalog
    @catalog ||= @sources.select { |source| source.kind == 'catalog' }
  end

  def times(text)
    text = text.to_s.gsub(AFTERNOON) { "#{(Regexp.last_match(1).to_i % 12) + 12}:#{Regexp.last_match(2) || '00'}" }
    text.scan(TIME).map { |hour, minutes_h, minutes_colon| format('%<h>02d:%<m>s', h: hour.to_i, m: minutes_h || minutes_colon || '00') }.uniq
  end

  def durations(text)
    digits = text.to_s.scan(DURATION).map { |number, unit, _| "#{number.to_i} #{singular(unit)}" }
    words = AiAgents::TextMatch.normalize(text).scan(SPELLED_DURATION).map { |number, unit| "#{SPELLED[number]} #{unit}" }
    digits | words
  end

  # In the customer's words, and the same time in weeks or months: 9 days are 1 week and 2 days.
  def customer_durations
    days = @said.scan(/\b(\d+)\s*dias?\b/i).flatten.map(&:to_i)
    durations(@customer_text.gsub(/horinha/i, 'hora')) | spelled_durations | yesterday | ages | calculated_durations |
      days.flat_map { |count| ["#{count / 7} semana", "#{count / 30} mes"] }.reject { |text| text.start_with?('0 ') }
  end

  def spelled_durations
    words = AiAgents::TextMatch.normalize(@said).gsub('horinha', 'hora').scan(/\b(#{SPELLED.keys.join('|')}) (dia|hora|semana|mes)(?:e?s)?\b/)
    words.map { |number, unit| "#{SPELLED[number]} #{unit}" }
  end

  # "Anteontem" is two days ago.
  def yesterday
    said = AiAgents::TextMatch.normalize(@said)
    { /\bontem\b/ => '1 dia', /\banteontem\b/ => '2 dia' }.filter_map { |word, days| days if said.match?(word) }
  end

  # "Errei, são 3", after "2 furadeiras por 4 dias": the calculation is for those 4 days. Not a
  # deadline: "em 4 dias", "até 4 dias".
  def calculated_durations
    durations(@reply.gsub(DEADLINE, ' ')).select { |text| @counts.include?(text.to_i) }
  end

  # "Começando às 19h, 4 horas vão até as 23h".
  def finishing_times
    hours = durations(@source_text).filter_map { |text| text.to_i if text.end_with?('hora') }
    times(@said).product(hours).map { |start, length| format('%<h>02d:%<m>s', h: (start.to_i + length) % 24, m: start.last(2)) }
  end

  # "E o irmão de 7?": the customer gave the age without the unit.
  def ages
    @said.scan(/\b\d{1,2}\b/).map { |number| "#{number.to_i} ano" }
  end

  def singular(unit)
    plain = AiAgents::TextMatch.normalize(unit)
    plain == 'meses' ? 'mes' : plain.sub(/(?<!me)s\z/, '')
  end

  def percents(text)
    words = AiAgents::TextMatch.normalize(text).scan(SPELLED_PERCENT).flatten.map { |word| PERCENT_WORDS[word] || word }
    (text.to_s.scan(PERCENT).flatten.map { |value| value.tr(',', '.').to_d } + words.map(&:to_d)).uniq
  end
end
