# Consent of each contact and the sending controls of each WhatsApp inbox.
class CreateOutreachControls < ActiveRecord::Migration[7.1]
  def change
    create_inbox_outreach_policies
    create_outreach_dispatches
    create_contact_communication_preferences
    create_contact_consent_events
  end

  private

  def create_inbox_outreach_policies # rubocop:disable Metrics/MethodLength
    create_table :inbox_outreach_policies do |t|
      t.references :account, null: false, index: true
      t.references :inbox, null: false, index: { unique: true }
      t.integer :daily_proactive_limit
      t.integer :daily_new_contact_limit
      t.boolean :hours_enabled, null: false, default: false
      t.string :hours_start, null: false, default: '09:00'
      t.string :hours_end, null: false, default: '18:00'
      t.integer :hours_days, array: true, null: false, default: [1, 2, 3, 4, 5]
      t.boolean :require_consent, null: false, default: false
      t.integer :failure_pause_threshold, default: 5
      t.integer :consecutive_failures, null: false, default: 0
      t.string :last_failure_kind
      t.boolean :failed_after_acceptance, null: false, default: false
      t.bigint :failed_contact_ids, array: true, null: false, default: []
      t.datetime :paused_at
      t.string :pause_reason
      t.bigint :paused_by_id
      t.datetime :risk_acknowledged_at
      t.bigint :risk_acknowledged_by_id
      t.timestamps
    end
  end

  def create_outreach_dispatches # rubocop:disable Metrics/MethodLength
    create_table :outreach_dispatches do |t|
      t.references :account, null: false, index: true
      t.bigint :inbox_id, null: false
      t.bigint :contact_id, null: false
      t.bigint :message_id
      t.bigint :campaign_id
      t.boolean :proactive, null: false, default: false
      t.boolean :new_contact, null: false, default: false
      t.string :origin, null: false
      t.string :status, null: false, default: 'attempted'
      t.string :failure_kind
      t.string :source_id
      t.integer :attempts, null: false, default: 1
      t.datetime :created_at, null: false
      t.index [:inbox_id, :created_at]
      t.index [:inbox_id, :contact_id]
      t.index :message_id, unique: true
      t.index [:inbox_id, :source_id], unique: true, where: 'source_id IS NOT NULL'
      t.index [:campaign_id, :contact_id], unique: true
    end
  end

  def create_contact_communication_preferences
    create_table :contact_communication_preferences do |t|
      t.references :account, null: false, index: true
      t.references :contact, null: false, index: { unique: true }
      t.string :marketing_status, null: false, default: 'unknown'
      t.datetime :marketing_changed_at
      t.boolean :do_not_contact, null: false, default: false
      t.datetime :do_not_contact_at
      t.timestamps
    end
  end

  def create_contact_consent_events
    create_table :contact_consent_events do |t|
      t.references :account, null: false, index: true
      t.references :contact, null: false, index: true
      t.string :decision, null: false
      t.string :purpose, null: false
      t.string :source, null: false
      t.string :note, limit: 500
      t.bigint :recorded_by_id
      t.bigint :message_id
      t.bigint :inbox_id
      t.datetime :created_at, null: false
    end
  end
end
