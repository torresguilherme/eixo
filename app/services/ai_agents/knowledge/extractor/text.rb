# Plain text and Markdown: read as one or more passages, split on blank lines
# so retrieval works per passage instead of one huge block. Markdown syntax is
# left as-is: the model reads it fine and the customer's file is not altered.
class AiAgents::Knowledge::Extractor::Text < AiAgents::Knowledge::Extractor::Base
  PARAGRAPH_CHAR_LIMIT = 4000

  def call
    text = read_text.gsub(/[ \t]+$/, '')
    unsupported('no_text') if text.blank?

    passages = split_passages(text)
    AiAgents::Knowledge::Extraction.new(passages: cap_characters(passages))
  end

  private

  def split_passages(text)
    text.split(/\n\s*\n/).filter_map do |block|
      block = block.strip
      next if block.blank?

      AiAgents::Knowledge::Extraction::Passage.new(text: block.truncate(PARAGRAPH_CHAR_LIMIT), page: nil)
    end
  end
end
