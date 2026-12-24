# In how many parts the company lets an amount be paid: "em até 4x sem juros, desde que cada
# parcela seja de pelo menos R$ 50", "em até 5x quando o total passa de R$ 500".
class AiAgents::Commerce::Instalments
  COUNT = /(\d{1,2})\s?(?:x|vezes|parcelas)\b/i
  LEAST_EACH = /parcela\w*[^.;!?]{0,40}?(?:pelo menos|minim\w+|a partir de|menos de)[^.;!?\d]{0,20}r\$\s?([\d.,]*\d)/
  ABOUT = Regexp.union(COUNT, /parcela/)

  def initialize(texts)
    sentences = texts.flat_map { |text| text.split(AiAgents::Commerce::Bypass::SENTENCE_END) }
    @sentences = sentences.map { |sentence| AiAgents::TextMatch.normalize_keeping_marks(sentence) }.grep(ABOUT)
  end

  def allow?(total, parts)
    offers = @sentences.select { |sentence| most(sentence) >= parts }
    offers.any? && total / parts >= least_each && within?(offers, total)
  end

  private

  def most(sentence)
    sentence.scan(COUNT).flatten.map(&:to_i).max.to_i
  end

  def least_each
    @least_each ||= @sentences.filter_map { |sentence| sentence[LEAST_EACH, 1] }.map { |amount| AiAgents::Guard::Money.parse(amount) }.max || 0
  end

  # One place may say only "em até 6x", and another from how much on.
  def within?(offers, total)
    from = offers.grep_v(LEAST_EACH).map { |sentence| sentence.gsub(COUNT, ' ') }
    ranges = from.filter_map { |sentence| AiAgents::Commerce::AmountRange.in(sentence) }.select(&:money?)
    ranges.empty? || ranges.any? { |range| range.cover?(total) }
  end
end
