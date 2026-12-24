# "Temos duas escadas: a de 6 m sai por R$ 30,00 e a de 9 m por R$ 48,00": the measure stands for
# the whole name. The checks read the reply with the names written out, so that each price and
# each measure is compared with the product it is of.
class AiAgents::Guard::ShortNames
  SHORT = /\b([ao]s?) de (\d+(?:[.,]\d+)?) ?(\p{L}{1,12})(?!\p{L})/

  # sources: the prompt registry; said: what the customer wrote.
  def initialize(sources:, said:)
    @names = sources.values.select { |source| source.kind == 'catalog' }.filter_map(&:name)
    @said = said
  end

  def expand(reply)
    talk = AiAgents::TextMatch.stems("#{@said} #{reply}")
    reply.to_s.gsub(SHORT) do |written|
      article, number, unit = Regexp.last_match.captures
      found = @names.select { |name| measure?(name, number, unit) && talk.include?(AiAgents::TextMatch.stems(name).first) }
      found.one? ? "#{article} #{found.first}" : written
    end
  end

  private

  def measure?(name, number, unit)
    name.match?(/(?<![\d.,])#{Regexp.escape(number)} ?#{Regexp.escape(unit)}(?!\p{L})/i)
  end
end
