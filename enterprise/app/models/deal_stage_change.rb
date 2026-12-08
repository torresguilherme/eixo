# == Schema Information
#
# Table name: deal_stage_changes
#
#  id            :bigint           not null, primary key
#  changed_at    :datetime         not null
#  from_status   :integer
#  note          :string
#  to_status     :integer
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  changed_by_id :bigint
#  deal_id       :bigint           not null
#  from_stage_id :bigint
#  to_stage_id   :bigint
#
# Indexes
#
#  index_deal_stage_changes_on_account_deal_changed_at  (account_id,deal_id,changed_at)
#  index_deal_stage_changes_on_account_id               (account_id)
#  index_deal_stage_changes_on_changed_by_id            (changed_by_id)
#  index_deal_stage_changes_on_deal_id                  (deal_id)
#  index_deal_stage_changes_on_from_stage_id            (from_stage_id)
#  index_deal_stage_changes_on_to_stage_id              (to_stage_id)
#
class DealStageChange < ApplicationRecord
  belongs_to :account
  belongs_to :deal
  belongs_to :from_stage, class_name: 'PipelineStage', optional: true
  belongs_to :to_stage, class_name: 'PipelineStage', optional: true
  belongs_to :changed_by, class_name: 'User', optional: true

  validates :changed_at, presence: true
  validate :associations_must_belong_to_account

  scope :chronological, -> { order(:changed_at, :id) }

  private

  def associations_must_belong_to_account
    [:deal, :from_stage, :to_stage].each do |association|
      record = public_send(association)
      errors.add(association, 'must belong to the same account') if record && record.account_id != account_id
    end

    return if changed_by.nil? || account.nil? || account.users.exists?(id: changed_by.id)

    errors.add(:changed_by, 'must belong to the same account')
  end
end
