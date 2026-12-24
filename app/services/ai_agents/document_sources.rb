# The pieces of the knowledge base found by AiAgents::Knowledge::Retriever, as prompt sources.
# A spreadsheet row goes whole, with its headers and its origin (document, sheet, line), so a
# price is quoted only for the product of that line; the guard treats these as company texts,
# never as catalog prices.
class AiAgents::DocumentSources
  # after: how many pieces the conversation already has, so that no code is used twice.
  def initialize(hits, after: 0)
    @hits = hits
    @after = after
  end

  def perform
    @hits.each_with_index.filter_map do |hit, index|
      text = AiAgents::Knowledge::Injection.clean(text_of(hit.piece))
      next if text.blank?

      AiAgents::PromptBuilder::Source.new(id: "K#{@after + index + 1}", kind: 'document', title: hit.source.name, text: text, origin: hit.origin)
    end
  end

  private

  def text_of(chunk)
    return chunk.data['text'].to_s if chunk.kind != 'row'

    headers = Array(chunk.data['headers'])
    values = Array(chunk.data['values'])
    cells = headers.each_with_index.map { |header, position| "#{header}: #{values[position]}".strip }.join(' | ')
    [chunk.sheet.present? ? "Aba #{chunk.sheet}" : nil, chunk.row_number ? "linha #{chunk.row_number}" : nil, cells]
      .compact.join(', ')
  end
end
