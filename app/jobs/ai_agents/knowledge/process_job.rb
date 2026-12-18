# Reads one knowledge source in the background: extraction is slow, so it never
# runs in a request. On the `low` queue so it never delays an answer; the
# ingestion itself handles a bad file (it records the reason), so only a
# transient database error is retried here.
class AiAgents::Knowledge::ProcessJob < ApplicationJob
  queue_as :low

  retry_on ActiveRecord::ConnectionNotEstablished, ActiveRecord::Deadlocked, ActiveRecord::LockWaitTimeout,
           wait: 10.seconds, attempts: 3

  def perform(source_id)
    source = AiKnowledgeSource.find_by(id: source_id)
    return if source.nil? || source.discarded_at.present?

    AiAgents::Knowledge::Ingestion.new(source).perform
  end
end
