# "Taxa de embarque de R$ 6 por pessoa", for two adults and a child who pay the ticket: three.
class AiAgents::Commerce::Checks::PerPerson
  EACH = /\bpor (?:pessoa|passageiro|participante|alun[oa]|convidado|pagante|hospede)\b/
  PERSON = /\b(?:adult\w+|crianc\w+|pesso\w+|idos\w+|passageir\w+|participante\w*|alun[oa]s?|pagantes?)\b/
  FEE = AiAgents::Commerce::Charges::FEE

  def initialize(values)
    @values = values
  end

  def problems(lines)
    fees, goods = lines.partition { |line| normalized(line.item).match?(FEE) }
    people = goods.select { |line| of_people?(line) }.sum(&:quantity)
    fees.select { |fee| short?(fee, people) }.map do |fee|
      AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, written: fee.price.clause,
                                                  reason: "a taxa é por pessoa e são #{people.to_i} na conta")
    end
  end

  private

  # One may be how the company bills it, and is for Count to say.
  def short?(fee, people)
    fee.quantity > 1 && fee.quantity < people && normalized("#{fee.price.name} #{fee.price.clause}").match?(EACH)
  end

  # Tickets, and not what people carry.
  def of_people?(line)
    normalized("#{line.item} #{line.price.name}").match?(PERSON)
  end

  def normalized(text)
    AiAgents::TextMatch.normalize(text)
  end
end
