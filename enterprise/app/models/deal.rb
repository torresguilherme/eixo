# == Schema Information
#
# Table name: deals
#
#  id                  :bigint           not null, primary key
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
#  value               :decimal(14,2)    default(0.0), not null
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
#  index_deals_on_account_id                                      (account_id)
#  index_deals_on_account_id_and_assignee_id                      (account_id,assignee_id)
#  index_deals_on_account_id_and_contact_id                       (account_id,contact_id)
#  index_deals_on_account_id_and_expected_close_date              (account_id,expected_close_date)
#  index_deals_on_account_id_and_status                           (account_id,status)
#  index_deals_on_account_pipeline_stage_position                 (account_id,pipeline_id,pipeline_stage_id,position)
#  index_deals_on_assignee_id                                     (assignee_id)
#  index_deals_on_company_id                                      (company_id)
#  index_deals_on_contact_id                                      (contact_id)
#  index_deals_on_lost_reason_id                                  (lost_reason_id)
#  index_deals_on_pipeline_id                                     (pipeline_id)
#  index_deals_on_pipeline_stage_id                               (pipeline_stage_id)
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
  has_many :deal_conversations, dependent: :destroy_async
  has_many :conversations, through: :deal_conversations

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
  validate :associations_must_belong_to_account
  validate :pipeline_stage_must_belong_to_pipeline
  validate :status_must_match_pipeline_stage
  validate :lost_reason_must_be_present_when_lost

  scope :ordered, -> { order(:position, :id) }

  private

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
