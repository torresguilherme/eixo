# "Quem se matricula em até 7 dias abate os R$ 30 da aula": an amount the company takes off,
# which has to go into the calculation as such and never be added.
class AiAgents::Commerce::Checks::Credit
  TAKEN_OFF = /\b(?:abat\w+|descontad\w+ d[aeo]s?|deduzid\w+)\b/

  THAT_AMOUNT = /\b(?:abat\w+|descont\w+|deduz\w+)\s+(?:esse|este|o)\s+valor\b/i

  def initialize(values)
    @values = values
  end

  def problems(lines)
    return [] unless lines.many?

    lines.select { |line| line.quantity.positive? && taken_off?(line.price) }.map do |line|
      AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, written: sentence(line.price),
                                                  reason: "a empresa abate o {#{line.price.code}}, não soma: use quantity -1")
    end
  end

  def taken_off?(price)
    price.source.present? && sentence(price).present?
  end

  private

  def sentence(price)
    sentences.find { |text| AiAgents::Guard::Money.scan(text).any? { |found| AiAgents::Guard::Money.same?(found[:amount], price.amount) } }
  end

  # "Custa R$ 30. Quem se matricula abate esse valor": the amount is in the sentence before.
  def sentences
    @sentences ||= @values.texts.flat_map { |text| taken_off_in(text.split(/(?<=[.;!?])\s|\n/)) }
  end

  def taken_off_in(sentences)
    sentences.each_with_index.filter_map do |own, index|
      next unless AiAgents::TextMatch.normalize(own).match?(TAKEN_OFF)

      own.match?(THAT_AMOUNT) && index.positive? ? "#{sentences[index - 1]} #{own}" : own
    end
  end
end
