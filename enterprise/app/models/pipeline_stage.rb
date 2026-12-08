# == Schema Information
#
# Table name: pipeline_stages
#
#  id          :bigint           not null, primary key
#  color       :string
#  name        :string           not null
#  position    :integer          default(0), not null
#  probability :integer
#  stage_type  :integer          default("open"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  account_id  :bigint           not null
#  pipeline_id :bigint           not null
#
# Indexes
#
#  index_pipeline_stages_on_account_id                 (account_id)
#  index_pipeline_stages_on_account_id_and_stage_type  (account_id,stage_type)
#  index_pipeline_stages_on_pipeline_id                (pipeline_id)
#  index_pipeline_stages_on_pipeline_id_and_position   (pipeline_id,position)
#
class PipelineStage < ApplicationRecord
  STAGE_TYPES = { open: 0, won: 1, lost: 2 }.freeze

  belongs_to :account
  belongs_to :pipeline
  # Deals are never removed as a side effect of deleting a stage; the
  # before_destroy guard below blocks the deletion while deals still exist.
  has_many :deals, dependent: nil

  # A stage type change takes the same row lock as deal writes before the guard
  # below reads the deals, so a deal written concurrently cannot slip past it.
  before_validation :lock_for_stage_change, on: :update, if: :will_save_change_to_stage_type?
  before_destroy :ensure_no_deals, prepend: true

  enum :stage_type, STAGE_TYPES, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validates :account, presence: true
  validates :probability,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100 },
            allow_nil: true
  validate :pipeline_belongs_to_account
  validate :stage_type_must_not_change_with_deals, on: :update

  scope :ordered, -> { order(:position, :id) }

  # Row lock shared by deal writes and stage-type changes on the same stage.
  # Deal writers lock their target stage before validating the deal (see
  # Deal#lock_pipeline_stage); a stage-type change locks itself through here
  # before checking whether it still has deals. Both hold the lock until the
  # surrounding transaction commits, and a deal write never holds more than one
  # stage lock (always after its own deal row), so the operations serialise
  # without a lock-ordering deadlock. Callers must already be in a transaction.
  def self.lock_row!(stage_id)
    lock.find(stage_id)
  end

  # Status a deal should carry while sitting in this stage. Centralised here so
  # creation and stage movement derive the deal status the same way.
  def deal_status
    return :won if won?
    return :lost if lost?

    :open
  end

  private

  def pipeline_belongs_to_account
    return if pipeline.nil? || pipeline.account_id == account_id

    errors.add(:pipeline, 'must belong to the same account')
  end

  def ensure_no_deals
    return if account.nil? || !deals.exists?

    errors.add(:base, I18n.t('errors.crm_pipeline.stage_has_deals'))
    throw :abort
  end

  # Locks this stage's row before the guard checks for deals. A separate instance
  # is returned because self still carries the pending stage_type change.
  def lock_for_stage_change
    self.class.lock_row!(id)
  end

  # A stage cannot change type while it holds deals: those deals carry a status
  # derived from the stage type, so switching it would leave them desynced.
  def stage_type_must_not_change_with_deals
    return unless will_save_change_to_stage_type? && deals.exists?

    errors.add(:stage_type, I18n.t('errors.crm_pipeline.stage_type_locked'))
  end
end
