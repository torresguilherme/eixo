# Cleans what the settings screen sent for an AI agent: keeps only the known
# keys, trims the texts and drops frequent questions without an answer, so
# what reaches the prompt is clean whatever came in.
class AiAgents::SettingsNormalizer
  TEXT_KEYS = (AiAgent::PROFILE_FIELDS + %w[business_type tone reply_length emoji_mode name_timing]).freeze

  def initialize(raw)
    @raw = (raw || {}).to_h.stringify_keys
  end

  def perform
    clean = @raw.slice(*TEXT_KEYS).transform_values { |value| value.to_s.strip }.compact_blank.merge(switches)
    clean['rules'] = Array(@raw['rules']).map(&:to_s).uniq - AiAgents::Rules::LEGACY_RULES if @raw.key?('rules')
    clean['faq'] = faq if @raw.key?('faq')
    clean['limits'] = limits if @raw['limits'].present?
    clean
  end

  private

  # "Resume after closing" is kept only when on: off is how every agent starts.
  def switches
    cast = ActiveModel::Type::Boolean.new
    { 'use_emojis' => (cast.cast(@raw['use_emojis']) if @raw.key?('use_emojis')),
      'resume_after_close' => cast.cast(@raw['resume_after_close']).presence }.compact
  end

  # Whole numbers for the known limits only; AiAgents::Limits clamps them.
  def limits
    @raw['limits'].to_h.stringify_keys.slice(*AiAgents::Limits::DEFAULTS.keys)
                  .transform_values { |value| Integer(value.to_s, exception: false) }.compact
  end

  def faq
    Array(@raw['faq']).filter_map do |entry|
      entry = entry.to_h.stringify_keys
      question = entry['question'].to_s.strip
      answer = entry['answer'].to_s.strip
      { 'question' => question, 'answer' => answer } if question.present? && answer.present?
    end
  end
end
