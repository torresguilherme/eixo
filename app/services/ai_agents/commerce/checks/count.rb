# The quantities have to be the customer's: written next to the item in their latest message
# about it, or worked out from what they said the way a person would.
class AiAgents::Commerce::Checks::Count
  MINIMUM = /\bminim[oa]\b|\bpelo menos\b/
  MAX_WRITTEN = 12

  def initialize(values, kase)
    @values = values
    @case = kase
  end

  def problems(lines)
    wrong = lines.reject { |line| said?(line, lines) || least_charged?(line.quantity) }
    wrong.map do |line|
      AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, reason: "a quantidade de \"#{line.item}\" não é a que o cliente disse")
    end
  end

  private

  def said?(line, lines)
    counted = @case.counted(line.stems)
    return [line.quantity, line.times].all? { |number| @case.quantity?(number, company: written(line)) } if counted.empty?

    same = lines.select { |other| other.price == line.price }.sum(&:quantity)
    given = [line.quantity, line.times, line.quantity * line.times, same]
    counted.intersect?(given) || counted.any? { |count| worked_from?(count, line) }
  end

  # "2 sessões por semana, 3 semanas", "32 adultos e 8 crianças".
  def worked_from?(count, line)
    (@case.numbers + written(line)).reject(&:zero?).any? do |number|
      [count * number, count + number, count - number, (count / number).ceil].include?(line.quantity)
    end
  end

  # Numbers of the company about the item: "4 mudas por metro".
  def written(line)
    @case.counts([line.price.name, line.price.line].compact.join(' ')).map(&:first).reject(&:zero?).uniq.first(MAX_WRITTEN)
  end

  # "De sexta a domingo são 30. Grupo menor paga o valor do mínimo": more than the customer said.
  def least_charged?(quantity)
    return false unless @case.numbers.any? { |number| number < quantity }

    @values.texts.flat_map(&:lines).any? do |line|
      AiAgents::TextMatch.normalize(line).match?(MINIMUM) && line.scan(/\d+/).map(&:to_i).include?(quantity.to_i)
    end
  end
end
