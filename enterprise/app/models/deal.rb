# == Schema Information
#
# Table name: deals
#
#  id                  :bigint           not null, primary key
#  ai_score            :integer
#  ai_score_band       :string
#  ai_score_model      :string
#  ai_score_summary    :text
#  ai_scored_at        :datetime
#  currency            :string
#  custom_attributes   :jsonb            not null
#  expected_close_date :date
#  last_activity_at    :datetime
#  loss_note           :string
#  name                :string           not null
#  position            :integer          default(0), not null
#  probability         :integer
#  source              :string
#  status              :integer          default("open"), not null
#  value               :decimal(14, 2)   default(0.0), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :bigint           not null
#  assignee_id         :bigint
#  company_id          :bigint
#  contact_id          :bigint
#  lost_reason_id      :bigint
#  pipeline_id         :bigint           not null
#  pipeline_stage_id   :bigint           not null
#
# Indexes
#
#  index_deals_on_account_id                          (account_id)
#  index_deals_on_account_id_and_ai_score             (account_id,ai_score)
#  index_deals_on_account_id_and_assignee_id          (account_id,assignee_id)
#  index_deals_on_account_id_and_contact_id           (account_id,contact_id)
#  index_deals_on_account_id_and_created_at           (account_id,created_at)
#  index_deals_on_account_id_and_expected_close_date  (account_id,expected_close_date)
#  index_deals_on_account_id_and_status               (account_id,status)
#  index_deals_on_account_pipeline_stage_position     (account_id,pipeline_id,pipeline_stage_id,position)
#  index_deals_on_assignee_id                         (assignee_id)
#  index_deals_on_company_id                          (company_id)
#  index_deals_on_contact_id                          (contact_id)
#  index_deals_on_lost_reason_id                      (lost_reason_id)
#  index_deals_on_pipeline_id                         (pipeline_id)
#  index_deals_on_pipeline_stage_id                   (pipeline_stage_id)
#
class Deal < ApplicationRecord
  STATUSES = { open: 0, won: 1, lost: 2 }.freeze

  belongs_to :account
  belongs_to :pipeline
  belongs_to :pipeline_stage
  belongs_to :contact, optional: true
  belongs_to :company, optional: true
  belongs_to :assignee, class_name: 'User', optional: true
  belongs_to :lost_reason, class_name: 'DealLossReason', optional: true

  has_many :deal_stage_changes, dependent: :destroy_async
  has_many :tasks, dependent: :destroy_async
  has_many :deal_automation_pending_executions, dependent: :destroy_async
  has_many :automation_flow_runs, dependent: :destroy_async
  has_many :deal_conversations, dependent: :destroy_async
  has_many :conversations, through: :deal_conversations
  has_many :proposals, dependent: :nullify
  has_many :proposal_documents, dependent: :nullify
  has_many :pix_charges, dependent: :nullify
  has_many :finance_transactions, dependent: :nullify
  has_many :calendar_events, dependent: :nullify

  enum :status, STATUSES, validate: true

  # Take the stage row lock before validating the status/stage relationship, so a
  # concurrent stage-type change cannot slip between the check and the write.
  before_validation :lock_pipeline_stage, if: :pipeline_stage_or_status_changed?

  validates :name, presence: true, length: { maximum: 255 }
  validates :account, presence: true
  validates :value, numericality: { greater_than_or_equal_to: 0 }
  validates :probability,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100 },
            allow_nil: true
  # Currencies feed Intl.NumberFormat on the client, so only ISO 4217 shaped
  # codes are accepted. Blank is allowed and falls back to the default currency.
  validates :currency, format: { with: /\A[A-Z]{3}\z/ }, allow_blank: true
  validate :associations_must_belong_to_account
  validate :pipeline_stage_must_belong_to_pipeline
  validate :status_must_match_pipeline_stage
  validate :lost_reason_must_be_present_when_lost

  before_validation :normalize_currency
  # Every persisted change (create, edit, stage move, close, reopen) counts as
  # activity, so "last activity" stays meaningful for rotting-deal reporting.
  before_save :mark_last_activity

  # Business events feed CRM automations. They are dispatched after commit so a
  # rolled-back transaction never fires a rule, and skipped when the change came
  # from an automation itself to avoid a rule triggering another rule in a loop.
  after_create_commit :dispatch_created_event
  after_update_commit :dispatch_changed_events

  scope :ordered, -> { order(:position, :id) }

  private

  def normalize_currency
    self.currency = currency.strip.upcase if currency.is_a?(String)
    self.currency = nil if currency.blank?
  end

  def mark_last_activity
    self.last_activity_at = Time.current
  end

  def dispatch_created_event
    return if performed_by_automation?

    Rails.configuration.dispatcher.dispatch(DEAL_CREATED, Time.zone.now, deal: self, performed_by: Current.executed_by)
  end

  def dispatch_changed_events
    return if performed_by_automation?

    dispatch_field_change_events
    dispatch_closed_event if saved_change_to_status? && (won? || lost?)
  end

  def dispatch_field_change_events
    dispatch_stage_changed_event if saved_change_to_pipeline_stage_id?
    dispatch_deal_updated_event if saved_change_to_value? || saved_change_to_expected_close_date?
  end

  def dispatch_stage_changed_event
    Rails.configuration.dispatcher.dispatch(DEAL_STAGE_CHANGED, Time.zone.now, deal: self, performed_by: Current.executed_by)
  end

  # Value and expected-close-date edits have no automation trigger of their own, but lead
  # scoring listens to them.
  def dispatch_deal_updated_event
    Rails.configuration.dispatcher.dispatch(DEAL_UPDATED, Time.zone.now, deal: self, performed_by: Current.executed_by)
  end

  def dispatch_closed_event
    Rails.configuration.dispatcher.dispatch(DEAL_CLOSED, Time.zone.now, deal: self, performed_by: Current.executed_by)
  end

  def performed_by_automation?
    Current.executed_by.is_a?(AutomationRule) || Current.executed_by.is_a?(Macro)
  end

  def associations_must_belong_to_account
    [:pipeline, :pipeline_stage, :contact, :company, :lost_reason].each do |association|
      record = public_send(association)
      errors.add(association, 'must belong to the same account') if record && record.account_id != account_id
    end

    return if assignee.nil? || account.nil? || account.users.exists?(id: assignee.id)

    errors.add(:assignee, 'must belong to the same account')
  end

  # The deal stage must live in the same pipeline as the deal. Cross-account
  # stages are already reported by associations_must_belong_to_account, so this
  # check only applies once the accounts match.
  def pipeline_stage_must_belong_to_pipeline
    return if pipeline.nil? || pipeline_stage.nil?
    return if pipeline_stage.account_id != account_id
    return if pipeline_stage.pipeline_id == pipeline_id

    errors.add(:pipeline_stage, 'must belong to the deal pipeline')
  end

  def lost_reason_must_be_present_when_lost
    errors.add(:lost_reason, 'must be present when the deal is lost') if lost? && lost_reason.nil?
  end

  # status is a denormalised projection of the stage type; keep the two in sync
  # so a deal can never be won/lost while sitting in an open stage (or vice versa).
  def status_must_match_pipeline_stage
    return if pipeline_stage.nil? || status.nil?
    return if pipeline_stage.deal_status.to_s == status

    errors.add(:status, I18n.t('errors.crm_pipeline.deal.status_must_match_stage'))
  end

  def pipeline_stage_or_status_changed?
    will_save_change_to_pipeline_stage_id? || will_save_change_to_status?
  end

  # Locks the target stage row through the protocol shared with PipelineStage and
  # refreshes the association, so the validation below reads the type that will
  # actually be committed. A no-op when the stage is not yet persisted.
  def lock_pipeline_stage
    return unless pipeline_stage&.persisted?

    pipeline_stage.lock!
  end
end
