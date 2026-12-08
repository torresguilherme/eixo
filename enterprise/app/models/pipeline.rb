# == Schema Information
#
# Table name: pipelines
#
#  id          :bigint           not null, primary key
#  description :string
#  is_default  :boolean          default(FALSE), not null
#  name        :string           not null
#  position    :integer          default(0), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  account_id  :bigint           not null
#
# Indexes
#
#  index_pipelines_on_account_id               (account_id)
#  index_pipelines_on_account_id_and_name      (account_id,name) UNIQUE
#  index_pipelines_on_account_id_and_position  (account_id,position)
#
class Pipeline < ApplicationRecord
  belongs_to :account
  has_many :pipeline_stages, dependent: :destroy_async
  # Deals are never removed as a side effect of deleting a pipeline; the
  # before_destroy guard below blocks the deletion while deals still exist.
  has_many :deals, dependent: nil

  # Prepended so the check runs before the pipeline_stages destroy_async hook:
  # a pipeline that still has deals is never deleted, and no stage deletion job
  # is enqueued. During account teardown the account row is already gone and the
  # deals are removed by the account's own dependency handling, so the guard
  # stays out of the way.
  before_destroy :ensure_no_deals, prepend: true

  # A pipeline becoming the default demotes any previous default, so an account
  # never ends up with two defaults (or the frontend picking one arbitrarily).
  # update_all writes only the flag and skips each record's callbacks, which is
  # what we want for this bulk demotion.
  before_save :demote_other_default_pipelines, if: :is_default?

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :account, presence: true

  scope :ordered, -> { order(:position, :id) }

  private

  def demote_other_default_pipelines
    account.pipelines.where.not(id: id).where(is_default: true).update_all(is_default: false) # rubocop:disable Rails/SkipsModelValidations
  end

  def ensure_no_deals
    return if account.nil? || !deals.exists?

    errors.add(:base, I18n.t('errors.crm_pipeline.pipeline_has_deals'))
    throw :abort
  end
end
