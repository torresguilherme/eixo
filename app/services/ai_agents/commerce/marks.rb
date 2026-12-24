# The marks the model writes where a result goes: {{t1}} the total, {{t1.2}} its second line,
# {{t1-t2}} the difference of two, {{t1/3}} each of three parts, {{v12}} a value of the company.
class AiAgents::Commerce::Marks
  REFERENCE = %r{\{{1,2}\s*((?:t\d+(?:\.\d+)?(?:\s*-\s*t\d+)?|v\d+)(?:\s*/\s*\d{1,3})?)\s*\}{1,2}}i
  WRITTEN = /(?:R\$\s*)?#{REFERENCE}/i
  # The code copied from the instructions, beside an amount already written: "R$ 7,00 {v12}".
  COPIED = /(?<=[\d%])\s*[({]{1,2}v\d+[)}]{1,2}/i

  # Results that are no total by themselves: a part of one, the price of each in a package.
  attr_reader :parts

  def initialize(quotes, values)
    @quotes = quotes
    @values = values
    @parts = []
  end

  def fill(text)
    text.to_s.gsub(COPIED, '').gsub(WRITTEN) do |written|
      match = Regexp.last_match
      reference = match[1].downcase.delete(' ')
      divided_wrong?(reference, match.pre_match) ? written : (amount_of(reference) || written)
    end
  end

  private

  # A total is only divided in the instalments the company offers, said as such: a deposit is a
  # percentage of the company, never a third because the model says so.
  def divided_wrong?(reference, before)
    parts = reference[%r{\At[^/]*/(\d+)}, 1].to_i
    return false if parts.zero?

    said = before.last(40).scan(AiAgents::Commerce::Bypass::INSTALMENTS).flatten.map(&:to_i)
    said.last != parts || instalments < parts
  end

  # The most the company divides in: "em até 4x sem juros".
  def instalments
    @instalments ||= @values.texts.flat_map { |text| text.scan(AiAgents::Commerce::Bypass::INSTALMENTS).flatten.map(&:to_i) }.max.to_i
  end

  def amount_of(reference)
    reference, parts = reference.split('/')
    return if parts && !parts.to_i.positive?
    return value_text(@values[reference], parts) if reference.start_with?('v')

    results = reference.split('-').map { |part| result(part) }
    share(results.reduce { |left, right| (left - right).abs }, parts) if results.all?
  end

  def result(reference)
    id, line = reference.split('.')
    quote = @quotes[id]
    return unless quote&.ok?
    return quote.total if line.nil?

    quote.lines[line.to_i - 1]&.total if line.to_i.positive?
  end

  def value_text(value, parts)
    return if value.nil?
    return share(value.amount, parts) unless value.percent?

    "#{(value.amount * 100).to_s('F').delete_suffix('.0').tr('.', ',')}%"
  end

  def share(amount, parts)
    if parts
      amount = (amount / parts.to_i).round(2, BigDecimal::ROUND_HALF_UP)
      @parts |= [amount]
    end
    AiAgents::Guard::Money.format(amount)
  end
end
