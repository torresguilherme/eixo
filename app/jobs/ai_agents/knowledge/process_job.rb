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

    revision = AiAgents::Knowledge::Ingestion.new(source).perform
    pin(source, revision) if revision&.reload&.ready?
  end

  private

  # The file is now the one the agent should use: it goes into the draft, for
  # the Laboratory to test, and reaches customers on publish. A source with no
  # agent (or one deleted meanwhile) is nothing to pin.
  def pin(source, revision)
    return if source.ai_agent.nil?

    former = source.revisions.ready.where.not(id: revision.id).max_by(&:number)
    AiAgents::Knowledge::Pin.new(source.ai_agent).replace(former, revision)
  end
end
