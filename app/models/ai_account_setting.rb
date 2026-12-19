# Company-wide AI agent settings. The pause stops every agent in every
# channel at once, before any other rule, including answers already queued.
class AiAccountSetting < ApplicationRecord
  include AiMonthlyBudget
  DEFAULT_MEMORY_RETENTION = 365
  MEMORY_RETENTION_RANGE = 30..730

  validates :memory_retention_days, inclusion: { in: MEMORY_RETENTION_RANGE }

  belongs_to :account
  belongs_to :paused_by, class_name: 'User', optional: true

  # The saved settings, or an unsaved default (nothing paused).
  def self.for(account)
    find_by(account_id: account.id) || new(account: account)
  end

  def self.paused?(account_id)
    where(account_id: account_id).where.not(paused_at: nil).exists?
  end

  def paused?
    paused_at.present?
  end

  def pause!(user)
    account.with_lock { update!(paused_at: Time.current, paused_by: user) }
  end

  def resume!
    account.with_lock { update!(paused_at: nil, paused_by: nil) }
  end
end
