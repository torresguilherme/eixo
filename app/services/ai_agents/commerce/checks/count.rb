# The quantities have to be the customer's: written next to the item in their latest message
# about it, or worked out from what they said the way a person would.
class AiAgents::Commerce::Checks::Count
  MINIMUM = /\bminim[oa]\b|\bpelo menos\b|\bequivalente a\b|\bcobrad\w+ como\b/
  PACKAGE = /\b(?:pacote|combo|kit) (?:\w+ ){0,3}\d/
  MAX_WRITTEN = 12

  # reply: with the package beside it, "8 avulsas dariam R$ 520" compares the two.
  def initialize(values, kase, reply = '')
    @reply = AiAgents::TextMatch.stems(reply)
    @values = values
    @case = kase
  end

  def problems(lines)
    wrong = lines.reject { |line| packages(line).include?(line.quantity) || said?(line, lines) || least_charged?(line.quantity) }
    wrong.map do |line|
      AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, reason: "a quantidade de \"#{line.item}\" não é a que o cliente disse")
    end
  end

  private

  def said?(line, lines)
    counted = counted(line)
    return [line.quantity, line.times].all? { |number| @case.quantity?(number.abs, company: written(line)) } if counted.empty?

    same = lines.select { |other| other.price == line.price }.sum(&:quantity)
    given = [line.quantity, line.times, line.quantity * line.times, same]
    counted.intersect?(given) || counted.any? { |count| worked_from?(count, line) }
  end

  # The "10 kg" of "ração de 10 kg" is part of the name, not how many.
  def counted(line)
    @case.counted(line.stems, except: @case.counts([line.item, line.price.name, line.price.subject].join(' ')))
  end

  # "2 sessões por semana, 3 semanas", "32 adultos e 8 crianças".
  def worked_from?(count, line)
    (@case.numbers + written(line)).reject(&:zero?).any? do |number|
      [count * number, count + number, count - number, (count / number).ceil].include?(line.quantity)
    end
  end

  # How many come in the packages of the same thing that the reply names.
  def packages(line)
    packages = @values.all.select { |value| AiAgents::TextMatch.normalize(value.name).match?(PACKAGE) }
    named = packages.select { |value| value.owner.intersect?(line.stems) && @reply.include?(value.owner.first) }
    named.flat_map { |value| @case.counts(value.name).map(&:first) }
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
