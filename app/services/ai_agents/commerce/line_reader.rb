# Turns a line the model asked for into values of the company, or says what is wrong with it.
# The model sends codes: an amount, a code nobody gave or a percentage the company did not
# write stop here.
class AiAgents::Commerce::LineReader
  Invalid = Class.new(StandardError)
  QUANTITIES = (BigDecimal('0.001')..100_000)

  # earlier: quotes already worked out, for "30% de sinal" of a total.
  def initialize(values, earlier)
    @values = values
    @earlier = earlier
  end

  def read(line)
    price = price(line[:value])
    raise Invalid, 'quantidade inválida' unless amounts(line, price).all? { |number| number && QUANTITIES.cover?(number) }

    AiAgents::Commerce::Line.new(item: line[:item], quantity: line[:quantity], times: line[:times], price: price,
                                 adjust: line[:adjust].uniq.map { |code| percentage(code) }, floor: floor(line[:floor]))
  end

  private

  # A negative quantity only for what the company says it takes off.
  def amounts(line, price)
    quantity = line[:quantity]
    quantity = quantity.abs if quantity && AiAgents::Commerce::Checks::Credit.new(@values).taken_off?(price)
    [quantity, line[:times]]
  end

  def price(code)
    quote = @earlier[code]
    return AiAgents::Commerce::Values::Value.new(code: code, kind: :price, amount: quote.total, clause: '', line: '') if quote&.ok?

    of_kind(code, :price?, 'não é um preço da empresa')
  end

  def percentage(code)
    of_kind(code, :percent?, 'não é um percentual da empresa')
  end

  def floor(code)
    # Anything else there is not used; the checks say what is missing.
    @values[code] if code.present? && @values[code]&.floor?
  end

  def of_kind(code, kind, otherwise)
    value = @values[code]
    raise Invalid, "#{code} #{otherwise}" unless value&.public_send(kind)

    value
  end
end
