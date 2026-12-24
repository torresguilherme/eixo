# Amounts of a reply that are no catalog price but are written somewhere: in a text or a
# spreadsheet of the company, about the same subject and for this case, or by the customer
# about their own order ("meu pedido deu 280 reais").
class AiAgents::Guard::WrittenAmounts
  THRESHOLD = /\b(?:acima|passar\w*|passam?|partir|minim[oa]|superior\w*|mais de)\b/
  OWN = /\b(?:seus?|suas?|voce (?:pagou|gastou|deu)|pedido de|compra de|sinal (?:foi )?de|os r|dos r|nos r|de r)\b/
  AMOUNT = /(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?/
  MAX_BASES = 6
  SENTENCE_END = AiAgents::Guard::Grounding::SENTENCE_END

  def initialize(sources:, reply:, customer_text:, said:)
    @sources = sources.reject { |source| source.kind == 'catalog' }
    @reply = reply.to_s
    @customer_text = customer_text.to_s
    @said = said.to_s
  end

  # What the reply may calculate from: its own amounts that are written somewhere, and the
  # ones it left out ("40 camisetas ficam em R$ 1.160,00", from R$ 29,00 each).
  def bases
    @bases ||= (in_reply + left_out).uniq.first(MAX_BASES)
  end

  def written?(found)
    in_text?(found) || of_customer?(found)
  end

  # For this quantity, day or kind of fee: see AiAgents::PriceTable.
  def in_table?(found)
    table.fits?(found[:amount], sentence: windows(found), talk: talk, quantities: quantities) ||
      (sentence(found).match?(/[+=]/) && fits_elsewhere?(found))
  end

  # The row that has the amount for another quantity, or nil.
  def misplaced(found)
    table.misplaced(found[:amount], sentence: sentence(found), talk: talk, quantities: quantities)
  end

  private

  # "1 semana + 2 diárias: R$ 290,00 + R$ 140,00", after "R$ 290,00 a semana".
  def fits_elsewhere?(found)
    AiAgents::Guard::Money.scan(@reply).any? do |other|
      other[:before] != found[:before] && AiAgents::Guard::Money.same?(other[:amount], found[:amount]) &&
        table.fits?(other[:amount], sentence: windows(other), talk: talk, quantities: quantities)
    end
  end

  # What names the column, nearest first: since the last amount, up to the next, the sentence.
  def windows(found)
    before = found[:before].split(SENTENCE_END).last.to_s
    after = found[:after].split(SENTENCE_END).first.to_s
    last = AiAgents::Guard::Money.scan(before).last
    following = AiAgents::Guard::Money.scan(after).first
    # "R$ 250,00 a semana, com caução de R$ 200,00": what comes right after goes first.
    [last ? last[:after] : before, after[/\A[^,;(]*/], following ? following[:before] : after, sentence(found)]
  end

  def in_reply
    AiAgents::Guard::Money.scan(@reply).select { |found| written?(found) || in_table?(found) }.pluck(:amount)
  end

  # Only from a spreadsheet, whose row says what the price is for: a fee of a text, left out of
  # the reply, could be the one of another city.
  def left_out
    table.fitting(sentence: @reply, talk: talk, quantities: quantities)
  end

  # "Grátis acima de R$ 250,00": the line has to be about what the sentence says.
  def in_text?(found)
    plain = AiAgents::TextMatch.normalize(sentence(found))
    stems = AiAgents::TextMatch.stems(plain)
    lines.any? do |line|
      next unless AiAgents::Guard::Money.scan(line).any? { |other| AiAgents::Guard::Money.same?(other[:amount], found[:amount]) }

      shared = (AiAgents::TextMatch.stems(line) & stems).size
      shared >= 2 || (shared.positive? && plain.match?(THRESHOLD) && AiAgents::TextMatch.normalize(line).match?(THRESHOLD))
    end
  end

  # What the customer said they pay, paid or ordered, read back as theirs.
  def of_customer?(found)
    return false unless said_amounts.any? { |amount| AiAgents::Guard::Money.same?(amount, found[:amount]) }

    AiAgents::TextMatch.normalize(sentence(found).gsub(/\d[\d.,]*/, ' ')).match?(OWN)
  end

  def said_amounts
    @said_amounts ||= @said.scan(AMOUNT).map { |whole, cents| BigDecimal("#{whole.delete('.')}.#{cents || 0}") }
  end

  # How many the customer wants, from the message being answered or else from before, and the
  # count the reply works with.
  def quantities
    @quantities ||= counts(@customer_text).presence || counts(@said).last(1).presence || counts(@reply)
  end

  def counts(text)
    text.to_s.gsub(AiAgents::Guard::Money::PATTERN, ' ').gsub(/\d+\s?%|\d+[:h]\d*/, ' ').scan(/\d+/).map(&:to_i).reject(&:zero?)
  end

  def talk
    @talk ||= [@reply, @customer_text].join("\n")
  end

  def sentence(found)
    before = found[:before].split(SENTENCE_END).last.to_s
    "#{before} #{found[:after].split(SENTENCE_END).first}"
  end

  # Spreadsheet rows are read by their columns instead.
  def lines
    @lines ||= @sources.flat_map { |source| source.text.to_s.lines }.reject { |line| line.include?(' | ') }
                       .flat_map { |line| line.split(/(?<=;)|(?<=\.)(?!\d)/) }
  end

  def table
    @table ||= AiAgents::PriceTable.new(@sources)
  end
end
