# Cleans what the settings screen sent for an AI agent: keeps only the known
# keys, trims the texts and drops frequent questions without an answer, so
# what reaches the prompt is clean whatever came in.
class AiAgents::SettingsNormalizer
  TEXT_KEYS = (AiAgent::PROFILE_FIELDS + %w[business_type tone reply_length]).freeze

  def initialize(raw)
    @raw = (raw || {}).to_h.stringify_keys
  end

  def perform
    clean = @raw.slice(*TEXT_KEYS).transform_values { |value| value.to_s.strip }.compact_blank
    clean['use_emojis'] = ActiveModel::Type::Boolean.new.cast(@raw['use_emojis']) if @raw.key?('use_emojis')
    clean['rules'] = Array(@raw['rules']).map(&:to_s).uniq if @raw.key?('rules')
    clean['faq'] = faq if @raw.key?('faq')
    clean
  end

  private

  def faq
    Array(@raw['faq']).filter_map do |entry|
      entry = entry.to_h.stringify_keys
      question = entry['question'].to_s.strip
      answer = entry['answer'].to_s.strip
      { 'question' => question, 'answer' => answer } if question.present? && answer.present?
    end
  end
end
