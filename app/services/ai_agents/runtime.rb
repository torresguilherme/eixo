# The agent as it answers one conversation or one test: a read-only copy of
# the AiAgent with a configuration applied (the published one, already in the
# columns, or a draft's) and one channel's overrides (its handover message,
# extra instructions and rules, and its inbox for the channel name, business
# hours and time zone). Usage limits always come from the saved agent: they
# are not versioned.
module AiAgents::Runtime
  # Saved columns that a version carries.
  COLUMNS = %w[name business_description instructions handoff_message use_catalog].freeze

  module_function

  # agent: the saved AiAgent; channel: an AiAgentChannel of it (or nil, for a
  # test outside any channel); config: a version's config (nil = published).
  def build(agent, channel: nil, config: nil)
    copy = agent.dup
    copy.id = agent.id
    apply(copy, config, live_limits: agent.settings['limits']) if config
    copy.inbox = channel ? channel.inbox : (copy.inbox || agent.channels.min_by(&:id)&.inbox)
    copy.knowledge_revision_ids = knowledge_revision_ids(config)
    apply_overrides(copy, overrides(channel, config))
    copy.readonly!
    copy
  end

  # The knowledge revisions the version in use pinned. The live path (no config)
  # reads the published version's pins on its own, so this stays nil there.
  def knowledge_revision_ids(config)
    Array(config.dig('knowledge', 'revision_ids')) if config
  end

  # A channel's overrides: from the draft being tested, else as published.
  def overrides(channel, config)
    return {} if channel.nil?

    (config ? config.dig('channels', channel.inbox_id.to_s) : channel.settings) || {}
  end

  # The configuration a version keeps, from the agent's columns, its channels
  # and the knowledge revisions it pins.
  def snapshot(agent)
    agent.attributes.slice(*COLUMNS).merge(
      'settings' => agent.settings.except('limits'),
      'channels' => agent.channels.to_h { |channel| [channel.inbox_id.to_s, channel.settings] },
      'knowledge' => { 'revision_ids' => agent.knowledge_revision_ids_for_search }
    )
  end

  # Writes a version's configuration into an agent (unsaved). Limits stay the
  # agent's own.
  def apply(agent, config, live_limits: agent.settings['limits'])
    agent.assign_attributes(config.slice(*COLUMNS))
    settings = config['settings'].to_h.except('limits')
    settings['limits'] = live_limits if live_limits.present?
    agent.settings = settings
  end

  def apply_overrides(copy, overrides)
    copy.handoff_message = overrides['handoff_message'] if overrides['handoff_message'].present?
    copy.instructions = [copy.instructions, overrides['instructions']].compact_blank.join("\n") if overrides['instructions'].present?
    return if overrides['rules'].blank?

    copy.settings = copy.settings.merge('rules' => (copy.rules + Array(overrides['rules'])).uniq)
  end
end
