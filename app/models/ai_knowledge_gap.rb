class AiKnowledgeGap < ApplicationRecord
  REASONS = %w[unknown_product unknown_attribute unknown_coverage unknown_policy unknown_deadline conflicting_information missing_answer].freeze
  EXAMPLE_LIMIT = 3

  belongs_to :account
  belongs_to :ai_agent

  validates :reason, inclusion: { in: REASONS }

  def knowledge_status(published_config, draft_config)
    return 'published' if matching_faq?(published_config)
    return 'draft' if matching_faq?(draft_config)

    'open'
  end

  def matching_faq?(config)
    return false if faq_question.blank?

    Array(config&.dig('settings', 'faq')).any? do |entry|
      entry['question'] == faq_question && Digest::SHA256.hexdigest(entry['answer']) == faq_answer_fingerprint
    end
  end
end
