# AI agent P1.1: several agents per company, each answering in one or more
# channels, with versioned configuration and a company-wide pause.
#
# - ai_agent_channels: which agent answers in which inbox (one agent per inbox),
#   how (auto, suggest, off), when, and the channel's own handover message,
#   instructions and rules.
# - ai_agent_versions: the published configuration and its history, plus at most
#   one draft per agent. Real conversations only read what was published.
# - ai_account_settings: the company-wide pause and, later, budget settings.
#
# Every existing agent gets a channel for its inbox (same schedule, answering
# automatically; its own on/off switch is kept) and a first published version
# with its current configuration, so nothing changes for customers.
#
# ai_agents.inbox_id stays, no longer required nor unique: it keeps the first
# channel, so the beta.15 image still finds its agents if rolled back to.
class CreateAiAgentChannelsAndVersions < ActiveRecord::Migration[7.1]
  VERSIONED_COLUMNS = %w[name business_description instructions handoff_message use_catalog].freeze

  def up
    create_channels
    create_versions
    create_account_settings
    change_column_null :ai_agents, :inbox_id, true
    remove_index :ai_agents, :inbox_id
    add_index :ai_agents, :inbox_id
    backfill
  end

  def down
    drop_table :ai_account_settings
    drop_table :ai_agent_versions
    drop_table :ai_agent_channels
    # Agents created without an inbox cannot exist in the previous schema.
    table('ai_agents').where(inbox_id: nil).delete_all
    remove_index :ai_agents, :inbox_id
    add_index :ai_agents, :inbox_id, unique: true
    change_column_null :ai_agents, :inbox_id, false
  end

  private

  def create_channels
    create_table :ai_agent_channels do |t|
      t.bigint :account_id, null: false
      t.bigint :ai_agent_id, null: false
      t.bigint :inbox_id, null: false
      t.string :mode, null: false, default: 'auto'
      t.string :schedule, null: false, default: 'always'
      t.jsonb :settings, null: false, default: {}
      t.timestamps
    end
    add_index :ai_agent_channels, :inbox_id, unique: true
    add_index :ai_agent_channels, :ai_agent_id
    add_index :ai_agent_channels, :account_id
  end

  def create_versions
    create_table :ai_agent_versions do |t|
      t.bigint :account_id, null: false
      t.bigint :ai_agent_id, null: false
      t.integer :number, null: false
      t.string :status, null: false, default: 'draft'
      t.jsonb :config, null: false, default: {}
      t.text :note
      t.bigint :created_by_id
      t.bigint :published_by_id
      t.datetime :published_at
      t.timestamps
    end
    add_index :ai_agent_versions, %i[ai_agent_id number], unique: true
    add_index :ai_agent_versions, %i[ai_agent_id status]
  end

  def create_account_settings
    create_table :ai_account_settings do |t|
      t.bigint :account_id, null: false
      t.datetime :paused_at
      t.bigint :paused_by_id
      t.jsonb :settings, null: false, default: {}
      t.timestamps
    end
    add_index :ai_account_settings, :account_id, unique: true
  end

  # Plain table classes: the migration must not depend on the app's models.
  def table(name)
    Class.new(ActiveRecord::Base) { self.table_name = name }
  end

  def backfill
    channels = table('ai_agent_channels')
    versions = table('ai_agent_versions')
    table('ai_agents').find_each do |agent|
      channels.create!(account_id: agent.account_id, ai_agent_id: agent.id, inbox_id: agent.inbox_id, mode: 'auto',
                       schedule: agent.schedule, settings: {})
      versions.create!(account_id: agent.account_id, ai_agent_id: agent.id, number: 1, status: 'published',
                       config: config(agent), published_at: agent.updated_at)
    end
  end

  def config(agent)
    agent.attributes.slice(*VERSIONED_COLUMNS)
         .merge('settings' => agent.settings.except('limits'), 'channels' => { agent.inbox_id.to_s => {} })
  end
end
