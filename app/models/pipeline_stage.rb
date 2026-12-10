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
#  index_pipeline_stages_on_account_id               (account_id)
#  index_pipeline_stages_on_account_id_and_stage_type (account_id,stage_type)
#  index_pipeline_stages_on_pipeline_id              (pipeline_id)
#  index_pipeline_stages_on_pipeline_id_and_position (pipeline_id,position)
#
class PipelineStage < ApplicationRecord
  STAGE_TYPES = { open: 0, won: 1, lost: 2 }.freeze

  belongs_to :account
  belongs_to :pipeline
  # Deals are never removed as a side effect of deleting a stage; the
  # before_destroy guard below blocks the deletion while deals still exist.
  has_many :deals, dependent: nil

  before_destroy :ensure_no_deals, prepend: true

  enum :stage_type, STAGE_TYPES, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validates :account, presence: true
  validates :probability,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100 },
            allow_nil: true
  validate :pipeline_belongs_to_account

  scope :ordered, -> { order(:position, :id) }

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
end
