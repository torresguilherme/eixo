# The companies of the agent's batteries as the sources of a prompt, and the values of their
# texts by "amount|words around it", so that a case does not depend on the codes.
module CommerceBattery
  module_function

  Source = AiAgents::PromptBuilder::Source

  def sources(company)
    [Source.new(id: 'D', kind: 'description', title: 'Sobre a empresa', text: company['about']),
     *profile(company), *faq(company), *catalog(company), *documents(company)].index_by(&:id)
  end

  def profile(company)
    company['settings'].slice(*AiAgents::PromptBuilder::PROFILE_LABELS.keys).map do |key, text|
      Source.new(id: "P:#{key}", kind: 'profile', title: AiAgents::PromptBuilder::PROFILE_LABELS[key], text: text)
    end
  end

  def faq(company)
    company['faq'].each_with_index.map do |(question, answer), i|
      Source.new(id: "F#{i + 1}", kind: 'faq', title: question, text: "P: #{question} R: #{answer}")
    end
  end

  def catalog(company)
    company['products'].each_with_index.map do |(name, price), i|
      amount = ActiveSupport::NumberHelper.number_to_currency(price, unit: 'R$ ', separator: ',', delimiter: '.')
      Source.new(id: "C#{i + 100}", kind: 'catalog', title: name, name: name, price: price.to_d, available: true, text: "#{name}: #{amount}")
    end
  end

  def documents(company)
    texts = company['files'].flat_map do |name, body|
      next [[name, body]] unless name.end_with?('csv')

      headers, *rows = body.lines.map { |line| line.strip.split(';') }
      rows.each_with_index.map { |row, i| [name, "linha #{i + 2}, #{headers.zip(row).map { |header, cell| "#{header}: #{cell}" }.join(' | ')}"] }
    end
    texts.each_with_index.map { |(name, text), i| Source.new(id: "K#{i + 1}", kind: 'document', title: name, text: text) }
  end

  # reference: also the id of a calculation before it ("t1").
  def code(values, reference, item)
    return reference if reference.match?(/\At\d+\z/)

    amount, words = reference.split('|', 2)
    kind = amount.end_with?('%') ? [:percent, amount.to_d] : [:money, amount.to_d]
    found = values.all.select { |value| value.fact == kind && around(value).include?(words) }
    raise "no value #{reference}" if found.empty?

    # Several rows of a table have the amount: the one of the item.
    stems = AiAgents::TextMatch.stems(item)
    found.max_by { |value| (AiAgents::TextMatch.stems([value.subject, value.name].compact.join(' ')) & stems).size }.code
  end

  def around(value)
    [value.header, value.name, value.clause].compact.join(' ')
  end

  # lists: the lines of t1, t2...
  def calculations(values, *lists)
    lists.each_with_index.map { |lines, i| { 'id' => "t#{i + 1}", 'lines' => lines.map { |line| requested(values, line) } } }
  end

  # The recorded claims name the sources of the evaluation's own prompt: the same text here.
  def claims(sources, declared)
    declared.map do |claim|
      kind = claim['source'].to_s.delete('[]')[0]
      stems = AiAgents::TextMatch.stems([claim['value'], claim['product']].join(' '))
      same_kind = sources.values.select { |source| source.id.start_with?(kind.to_s) }
      match = same_kind.max_by { |source| (AiAgents::TextMatch.stems(source.text) & stems).size }
      claim.merge('source' => match&.id.to_s)
    end
  end

  def requested(values, line)
    item, price, quantity, times, adjust, floor = line
    { 'item' => item, 'value' => code(values, price, item), 'quantity' => quantity, 'times' => times,
      'adjust' => Array(adjust).map { |percent| code(values, percent, item) }, 'floor' => floor ? code(values, floor, item) : '' }
  end
end
