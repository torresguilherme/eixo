# Says a condition back in plain words, for the person confirming it and for the agent. Written
# from the stored terms and never from the original text, so a wrong reading shows.
class CommercialRules::Sentence
  def self.money(value)
    ActiveSupport::NumberHelper.number_to_currency(value.to_d, format: 'R$ %n', separator: ',', delimiter: '.', precision: 2)
  end

  def self.number(value)
    value.to_d.to_s('F').sub(/\.0+\z/, '').tr('.', ',')
  end

  # names: { product id => name } and { 'c' => { category id => name } }, to say many at once.
  # brief: only what and when, for a customer.
  def initialize(rule, products: {}, categories: {}, brief: false)
    @brief = brief
    @rule = rule
    @terms = rule.terms
    @products = products
    @categories = categories
  end

  def to_s
    parts = [send(@rule.kind), scope, *@rule.conditions.map { |condition| circumstance(condition) }, validity].compact_blank
    text = parts.join(', ')
    "#{text[0].upcase}#{text[1..]}."
  end

  private

  def say(key, **values)
    I18n.t("commercial_rules.sentence.#{key}", **values)
  end

  def money(value)
    self.class.money(value)
  end

  def price
    return say('price', amount: money(@terms['amount'])) if @terms['tiers'].blank?

    unit = @terms['tier_by'] == 'times' ? 'times' : 'quantity'
    rows = @terms['tiers'].map do |tier|
      key = tier['to'].present? ? 'tier' : 'tier_open'
      say(key, from: self.class.number(tier['from']), to: self.class.number(tier['to'] || 0), amount: money(tier['amount']))
    end
    "#{say("price_by_#{unit}")} #{rows.join('; ')}"
  end

  def package
    text = say("package_#{@terms['by']}", size: self.class.number(@terms['size']), amount: money(@terms['amount']))
    "#{text} (#{say("extra_#{@terms['extra']}")})"
  end

  def discount
    text = @terms['percent'] ? say('discount', value: "#{self.class.number(@terms['percent'])}%") : say('discount_amount', value: per(@terms))
    text += " #{say('after', count: @terms['after_times'].to_i + 1)}" if @terms['after_times']
    @brief ? text : "#{text} (#{say("combine_#{@terms['combine']}")})"
  end

  def surcharge
    say('surcharge', value: @terms['percent'] ? "#{self.class.number(@terms['percent'])}%" : per(@terms))
  end

  def fee
    say(@terms['required'] ? 'fee_required' : 'fee_optional', name: @rule.name, value: per(@terms))
  end

  def per(terms)
    "#{money(terms['amount'])} #{say("per_#{terms['per']}")}"
  end

  def freight
    rows = @terms['rows'].map { |row| "#{row['places'].join(', ')}: #{delivery(row)}" }
    rows << "#{say('other_places')}: #{@terms['others'] ? delivery(@terms['others']) : say('ask_team')}"
    "#{say('freight')} #{rows.join('; ')}"
  end

  def delivery(row)
    text = row['amount'].to_d.zero? ? say('free') : money(row['amount'])
    text += " (#{say("free_#{row['free_op']}", value: money(row['free_from']))})" if row['free_from']
    text += " (#{say('delivery_minimum', value: money(row['minimum']))})" if row['minimum']
    text
  end

  def minimum
    value = @terms['measure'] == 'subtotal' ? money(@terms['value']) : self.class.number(@terms['value'])
    say("minimum_#{@terms['measure']}_#{@terms['action']}", value: value)
  end

  def installments
    text = say('installments', max: @terms['max'])
    text += ", #{say('min_installment', value: money(@terms['min_installment']))}" if @terms['min_installment']
    text += ", #{say("total_#{@terms['min_total_op']}", value: money(@terms['min_total']))}" if @terms['min_total']
    text
  end

  def scope
    return if @brief || @rule.kind == 'installments'

    names = names_of('products', @products) + names_of('categories', @categories).map { |name| say('category', name: name) }
    except = names_of('except', @products)
    text = names.any? ? say('for', names: names.to_sentence) : general
    text = [text, say('except', names: except.to_sentence)].compact.join(' ') if except.any?
    @terms['together'] ? [text, "(#{say('together')})"].compact.join(' ') : text
  end

  def names_of(key, known)
    Array(@rule.scope[key]).map { |id| known[id] || say('missing_product') }
  end

  def general
    say('for_all') if @rule.kind.in?(%w[discount surcharge])
  end

  def circumstance(condition)
    field = condition['field']
    return compared(condition) if CommercialRules::Kinds.numeric?(field)

    case field
    when 'question' then say(condition['expects'] ? 'question_yes' : 'question_no', label: condition['label'])
    when 'delivery' then say("delivery_#{condition['value']}")
    else say("#{field}_#{condition['op'] || 'in'}", values: any_of(values_of(condition)))
    end
  end

  def any_of(values)
    values.to_sentence(two_words_connector: say('or'), last_word_connector: say('or'))
  end

  def compared(condition)
    format = condition['field'] == 'subtotal' ? method(:money) : self.class.method(:number)
    text = say("op_#{condition['op']}", value: format.call(condition['value']), max: (format.call(condition['max']) if condition['max']))
    say("when_#{condition['field']}", value: text)
  end

  def values_of(condition)
    case condition['field']
    when 'weekday' then condition['values'].map { |day| I18n.t('date.day_names')[day] }
    when 'payment' then condition['values'].map { |way| say("payment.#{way}") }
    when 'period' then condition['periods'].map { |period| say('between_days', from: day(period['from']), to: day(period['to'])) }
    else condition['values']
    end
  end

  def day(month_and_day)
    month_and_day.split('-').reverse.join('/')
  end

  def validity
    from, till = @terms.values_at('valid_from', 'valid_until').map { |date| Date.iso8601(date).strftime('%d/%m/%Y') if date }
    return say('valid_between', from: from, to: till) if from && till

    from ? say('valid_from', from: from) : (say('valid_until', to: till) if till)
  end
end
