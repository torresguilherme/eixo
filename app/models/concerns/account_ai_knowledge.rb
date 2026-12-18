# The company's AI knowledge base: uploaded documents, typed text and the
# conflicts found while reading them.
module AccountAiKnowledge
  extend ActiveSupport::Concern

  included do
    has_many :ai_knowledge_sources, dependent: :destroy_async
    has_many :ai_knowledge_revisions, dependent: :destroy_async
    has_many :ai_knowledge_chunks, dependent: :destroy_async
    has_many :ai_knowledge_conflicts, dependent: :destroy_async
  end
end
