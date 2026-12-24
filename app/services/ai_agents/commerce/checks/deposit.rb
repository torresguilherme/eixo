# A deposit is the company's percentage of a total, and never a total by itself.
class AiAgents::Commerce::Checks::Deposit
  DEPOSIT = /\b(?:sinal|entrada|deposito|deposit)\b/

  TOTAL = /\btotal\b[^.!?{]{0,30}\{/i

  # The customer who asks for the deposit gets it from the goods, as long as it is not called the total.
  def initialize(values, kase, reply)
    @values = values
    @asked = deposit?(kase.text) && !reply.match?(TOTAL)
  end

  def problems(lines)
    wrong = lines.select { |line| line.price.source.nil? && line.adjust.empty? }.any? { |line| deposit?(line.item) }
    (wrong ? [problem] : []) + lines.filter_map { |line| taken_for_a_discount(line) }
  end

  private

  # "Sinal de 30%", on the price of the goods: that is what is paid first, not what they cost.
  def taken_for_a_discount(line)
    part = line.adjust.find { |value| value.kind == :part && deposit?(value.clause) }
    return if part.nil? || line.price.source.nil? || deposit?(line.item) || @asked

    AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, written: part.clause, reason: "o {#{part.code}} é o sinal, não o preço")
  end

  def problem
    part = @values.all.find { |value| value.kind == :part && deposit?(value.clause) }
    reason = part ? "o sinal é o percentual {#{part.code}} (adjust)" : 'a empresa não diz de quanto é o sinal'
    AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, reason: reason, written: part&.clause)
  end

  def deposit?(text)
    AiAgents::TextMatch.normalize(text).match?(DEPOSIT)
  end
end
