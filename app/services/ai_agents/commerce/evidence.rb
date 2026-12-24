# What is kept of the calculations of an answer: enough to show how each amount came about and to
# work it out again before sending. No instruction or raw output of the model.
class AiAgents::Commerce::Evidence
  def self.of(result, context)
    settlement = result.parsed&.dig(:settlement)
    { calculations: Array(settlement&.entries).select(&:quote).map { |entry| calculation(entry) }, prices: prices(result, context),
      conditions_version: (context.conditions_version if commercial?(result)) }.compact_blank
  end

  # Opening hours are not affected by a new fee.
  def self.commercial?(result)
    result.reply.to_s.match?(/R\$|%/) || result.accepted_source_ids.any? { |id| id.start_with?('CC') }
  end
  private_class_method :commercial?

  def self.calculation(entry)
    entry.quote.to_h.except(:conflicts, :optional, :book_version).merge(
      request: entry.request, text: entry.text, fingerprint: entry.quote.fingerprint, conflicts: entry.quote.conflicts
    )
  end
  private_class_method :calculation

  # The list prices the answer relied on, to be compared when it is about to go.
  def self.prices(result, context)
    amounts = AiAgents::Guard::Money.scan(result.reply).map { |found| found[:amount].to_d }
    cited = context.sources.values.select { |source| source.kind == 'catalog' && amounts.include?(source.price) }
    cited.to_h { |source| [source.id, source.price.to_s('F')] }
  end
  private_class_method :prices
end
