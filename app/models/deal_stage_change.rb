# == Schema Information
#
# Table name: deal_stage_changes
#
#  id            :bigint           not null, primary key
#  from_status   :integer
#  note          :string
#  to_status     :integer
#  changed_at    :datetime         not null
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
#  index_deal_stage_changes_on_account_deal_changed_at (account_id,deal_id,changed_at)
#  index_deal_stage_changes_on_account_id              (account_id)
#  index_deal_stage_changes_on_changed_by_id           (changed_by_id)
#  index_deal_stage_changes_on_deal_id                 (deal_id)
#  index_deal_stage_changes_on_from_stage_id           (from_stage_id)
#  index_deal_stage_changes_on_to_stage_id             (to_stage_id)
#
class DealStageChange < ApplicationRecord
  include Events::Types

  belongs_to :account
  belongs_to :deal
  belongs_to :from_stage, class_name: 'PipelineStage', optional: true
  belongs_to :to_stage, class_name: 'PipelineStage', optional: true
  belongs_to :changed_by, class_name: 'User', optional: true

  validates :changed_at, presence: true
  validate :associations_must_belong_to_account

  scope :chronological, -> { order(:changed_at, :id) }

  after_create_commit :dispatch_events

  def stage_changed?
    from_stage_id != to_stage_id
  end

  def closed_as
    return if from_status == to_status

    Deal.statuses.key(to_status).presence_in(%w[won lost])
  end

  private

  # One history row can be both a stage move and a closure (dragging a deal into
  # a won stage), so each event is decided on its own.
  def dispatch_events
    dispatch_deal_event(DEAL_STAGE_CHANGED) if stage_changed?
    dispatch_deal_event(DEAL_WON) if closed_as == 'won'
    dispatch_deal_event(DEAL_LOST) if closed_as == 'lost'
  end

  def dispatch_deal_event(event_name)
    Rails.configuration.dispatcher.dispatch(event_name, Time.zone.now, deal: deal, deal_stage_change: self,
                                                                       performed_by: Current.executed_by)
  end

  def associations_must_belong_to_account
    [:deal, :from_stage, :to_stage].each do |association|
      record = public_send(association)
      errors.add(association, 'must belong to the same account') if record && record.account_id != account_id
    end

    return if changed_by.nil? || account.nil? || account.users.exists?(id: changed_by.id)

    errors.add(:changed_by, 'must belong to the same account')
  end
end
