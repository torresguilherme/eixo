# Keeps an AI agent's knowledge pins in step with its sources.
#
# The version in use pins which revisions the agent may search (see
# docs/AGENTE_IA_P1.md). A new or replaced file is written into the agent's
# draft, so it can be tested in the Laboratory, and only reaches customers when
# the draft is published; until then the previous revision keeps answering. The
# pins live in the version config, so publishing already carries them.
#
# Turning a source off, deleting it or letting it expire needs no pin change:
# the retriever filters those out at query time, for every version.
class AiAgents::Knowledge::Pin
  def initialize(agent, user: nil)
    @agent = agent
    @user = user
  end

  # Adds a ready revision to the draft's set (used when a source is created or
  # uploaded again). No-op when the revision is already pinned.
  def add(revision)
    edit { |ids| (ids + [revision.id]).uniq }
  end

  # Swaps a source's former revision for the new one, so a replaced file never
  # answers alongside the copy it replaced.
  def replace(former, revision)
    edit { |ids| ((ids - [former&.id].compact) + [revision.id]).uniq }
  end

  private

  def edit
    AiAgents::Versions.new(@agent, user: @user).edit! do |config|
      ids = yield(Array(config.dig('knowledge', 'revision_ids')))
      { 'knowledge' => { 'revision_ids' => ids } }
    end
  end
end
