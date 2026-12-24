# The value has to be of the thing being charged, and no other price of the company closer to
# the case: another product, another quantity, another date.
class AiAgents::Commerce::Checks::Item
  Problem = AiAgents::Commerce::Conditions::Problem
  # A longer first column is a sentence, not the name of a product.
  LONGEST_NAME = 6

  def initialize(values, kase, conditions)
    @values = values
    @case = kase
    @conditions = conditions
  end

  def problems(lines)
    lines.filter_map { |line| wrong_product(line) || better_price(line, lines) }
  end

  private

  def wrong_product(line)
    price = line.price
    shared = (AiAgents::TextMatch.stems(price.about) & line.stems).size
    return misfit("o valor #{price.code} não é de \"#{line.item}\"", price.line) if shared.zero? || only_by_the_title?(line)

    misfit("o valor #{price.code} é de outro produto", price.line) if closer_product?(line, shared) || asked_another?(price)
  end

  # "Matrícula", and an amount that only has it in the title of the text, where another sentence
  # says how much the matrícula is.
  def only_by_the_title?(line)
    price = line.price
    return false if price.row || price.name || AiAgents::TextMatch.stems(price.line).intersect?(line.stems)

    beside = @values.all.select { |other| other.price? && other.source.title == price.source.title }
    beside.any? { |other| AiAgents::TextMatch.stems(other.line).intersect?(line.stems) }
  end

  def closer_product?(line, shared)
    owners.any? { |owner| !same?(owner, line.price.owner) && (owner & line.stems).size > shared }
  end

  # The customer named one product and the calculation is of another one of the same list, which
  # the reply does not even name.
  def asked_another?(price)
    mine = distinctive(price.owner)
    return false if mine.empty? || mine.intersect?(AiAgents::TextMatch.stems([@case.said, @conditions.reply].join(' ')))

    asked = AiAgents::TextMatch.stems(@case.text)
    others_of_list(price).any? { |words| (words - asked).empty? }
  end

  # The words that only each of the other products of its list has.
  def others_of_list(price)
    owners = list_of(price).map(&:owner).uniq.reject { |owner| same?(owner, price.owner) }
    owners.map { |owner| distinctive(owner) }.compact_blank
  end

  def list_of(price)
    @values.all.select { |value| value.price? && [value.source.kind, value.source.title] == [price.source.kind, price.source.title] }
  end

  # The words no other product has.
  def distinctive(owner)
    owner - owners.reject { |other| same?(other, owner) }.flatten
  end

  def owners
    @owners ||= @values.all.select(&:price?).map(&:owner).compact_blank.uniq.reject { |owner| owner.size > LONGEST_NAME }
  end

  def same?(one, other)
    (one - other).empty? || (other - one).empty?
  end

  def better_price(line, lines)
    rival = @conditions.rival(line.price, line, lines)
    return Problem.of(:misfit, "para esta quantidade o preço é o {#{rival.code}}", rival, fix: change(line, rival)) if rival

    dated = @conditions.dated_rival(line.price)
    Problem.of(:misfit, "para esta data o preço é o {#{dated.code}}", dated, fix: change(line, dated)) if dated
  end

  def change(line, value)
    { from: line.price.code, value: value.code }
  end

  def misfit(reason, written)
    Problem.new(kind: :misfit, reason: reason, written: written)
  end
end
