# A deposit is the company's percentage of a total, and never a total by itself.
class AiAgents::Commerce::Checks::Deposit
  DEPOSIT = /\b(?:sinal|entrada|deposito|deposit)\b/

  def initialize(values)
    @values = values
  end

  def problems(lines)
    wrong = lines.select { |line| line.price.source.nil? && line.adjust.empty? }.any? { |line| deposit?(line.item) }
    wrong ? [problem] : []
  end

  private

  def problem
    part = @values.all.find { |value| value.kind == :part && deposit?(value.clause) }
    reason = part ? "o sinal é o percentual {#{part.code}} (adjust)" : 'a empresa não diz de quanto é o sinal'
    AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, reason: reason, written: part&.clause)
  end

  def deposit?(text)
    AiAgents::TextMatch.normalize(text).match?(DEPOSIT)
  end
end
