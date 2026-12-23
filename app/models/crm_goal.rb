# == Schema Information
#
# Table name: crm_goals
#
#  id               :bigint           not null, primary key
#  period_start     :date             not null
#  target_value     :decimal(14, 2)   default(0.0), not null
#  target_won_count :integer          default(0), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint           not null
#  user_id          :bigint
#
# Indexes
#
#  index_crm_goals_on_account_id           (account_id)
#  index_crm_goals_on_account_period_team  (account_id,period_start) UNIQUE WHERE (user_id IS NULL)
#  index_crm_goals_on_account_period_user  (account_id,period_start,user_id) UNIQUE WHERE (user_id IS NOT NULL)
#  index_crm_goals_on_user_id              (user_id)
#
# A monthly sales target: won value and/or number of won deals, for one
# salesperson or, with no user, for the whole team.
class CrmGoal < ApplicationRecord
  include CanonicalMoney

  canonical_money :target_value

  belongs_to :account
  belongs_to :user, optional: true

  validates :period_start, presence: true
  validates :target_value, numericality: { greater_than_or_equal_to: 0 }
  validates :target_won_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :user_id, uniqueness: { scope: [:account_id, :period_start] }
  validate :user_must_belong_to_account

  # Goals are monthly, so any date given is stored as the first day of its month.
  before_validation :normalize_period_start

  scope :for_month, ->(date) { where(period_start: date.to_date.beginning_of_month) }

  def period_range
    period_start.beginning_of_month.beginning_of_day..period_start.end_of_month.end_of_day
  end

  private

  def normalize_period_start
    self.period_start = period_start&.beginning_of_month
  end

  def user_must_belong_to_account
    return if user.nil? || account.nil? || account.users.exists?(id: user.id)

    errors.add(:user, 'must belong to the same account')
  end
end
