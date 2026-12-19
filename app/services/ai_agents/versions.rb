# Draft, publish, restore and discard for an AI agent's configuration (see
# AiAgentVersion). All writes run under a lock on the agent row, so two
# people saving at once never create two drafts or two versions with the same
# number, and a publish never mixes two drafts.
#
#   versions = AiAgents::Versions.new(agent, user: current_user)
#   versions.edit!('name' => 'Lia', 'settings' => { 'tone' => 'formal' })  # the draft, created on first edit
#   versions.publish!(note: 'Tom mais formal')
#   versions.restore!(old_version)                                          # into the draft
class AiAgents::Versions
  class NoDraftError < StandardError; end
  class StaleDraftError < StandardError; end

  # Keys of a configuration, as AiAgents::Runtime.snapshot writes them.
  CONFIG_KEYS = (AiAgents::Runtime::COLUMNS + %w[settings channels knowledge]).freeze

  def initialize(agent, user: nil)
    @agent = agent
    @user = user
  end

  def draft
    @agent.versions.find_by(status: 'draft')
  end

  def published
    @agent.versions.find_by(status: 'published')
  end

  # The draft with `changes` merged in (settings and channels key by key).
  # Raises ActiveRecord::RecordInvalid when the result would not be a valid agent.
  def edit!(changes = nil, revision: nil, **config_changes)
    locked do
      version = draft
      verify_revision!(version || published, revision)
      version ||= new_draft(AiAgents::Runtime.snapshot(@agent))
      changes = yield(version.config) if block_given?
      config = merge(version.config, changes || config_changes)
      validate!(config)
      version.update!(config: config, created_by: version.created_by || @user)
      version
    end
  end

  # Puts the draft in use: the agent's columns and each channel's overrides.
  def publish!(note: nil, revision: nil)
    locked do
      version = draft
      raise NoDraftError if version.nil?
      raise StaleDraftError if revision && revision != version.revision

      AiAgents::Runtime.apply(@agent, version.config)
      @agent.save!
      @agent.channels.each { |channel| channel.update!(settings: version.config.dig('channels', channel.inbox_id.to_s) || {}) }
      @agent.versions.where(status: 'published').update_all(status: 'archived', updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
      version.update!(status: 'published', note: note.presence, published_by: @user, published_at: Time.current)
      version
    end
  end

  # Copies an old version into the draft. Nothing changes for customers
  # until the draft is published.
  def restore!(version)
    locked do
      config = version.config.deep_dup
      validate!(config)
      current = draft
      next current.tap { current.update!(config: config) } if current

      new_draft(config)
    end
  end

  def discard!(revision: nil)
    locked do
      version = draft
      verify_revision!(version, revision)
      version&.destroy!
    end
  end

  # The first version of a new agent, published. The beta.15 settings screen
  # creates agents already in use; the new central creates them as drafts.
  def start!
    locked do
      new_draft(AiAgents::Runtime.snapshot(@agent)).tap do |version|
        version.update!(status: 'published', published_by: @user, published_at: Time.current)
      end
    end
  end

  # The first version of a new agent, kept as a draft: nothing reaches
  # customers until the draft is reviewed and published.
  def start_draft!
    locked { new_draft(AiAgents::Runtime.snapshot(@agent)) }
  end

  private

  def verify_revision!(version, revision)
    raise StaleDraftError if revision && revision != version&.revision.to_s
  end

  def locked(&)
    @agent.with_lock(&)
  end

  def new_draft(config)
    number = (@agent.versions.maximum(:number) || 0) + 1
    @agent.versions.create!(account_id: @agent.account_id, number: number, status: 'draft', config: config, created_by: @user)
  end

  def merge(config, changes)
    changes = changes.to_h.deep_stringify_keys.slice(*CONFIG_KEYS)
    merged = config.deep_dup.merge(changes.except('settings', 'channels'))
    merged['settings'] = config['settings'].to_h.merge(changes['settings'].to_h) if changes.key?('settings')
    merged['channels'] = merge_channels(config['channels'].to_h, changes['channels'].to_h) if changes.key?('channels')
    merged
  end

  def merge_channels(current, changes)
    changes.each_with_object(current.dup) do |(inbox_id, overrides), result|
      result[inbox_id.to_s] = AiAgentChannel.clean_overrides(overrides)
    end
  end

  # A configuration is valid when the agent with it applied is valid; the
  # settings go through the same cleaning as a saved agent.
  def validate!(config)
    candidate = @agent.dup
    AiAgents::Runtime.apply(candidate, config, live_limits: @agent.settings['limits'])
    candidate.validate!
    config['settings'] = candidate.settings.except('limits')
    config
  end
end
