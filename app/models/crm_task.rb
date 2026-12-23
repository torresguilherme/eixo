# == Schema Information
#
# Table name: crm_tasks
#
#  id              :bigint           not null, primary key
#  completed_at    :datetime
#  description     :text
#  due_at          :datetime         not null
#  reminded_at     :datetime
#  title           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :bigint           not null
#  assignee_id     :bigint
#  contact_id      :bigint
#  conversation_id :bigint
#  created_by_id   :bigint
#  deal_id         :bigint
#
# Indexes
#
#  index_crm_tasks_on_account_id                                   (account_id)
#  index_crm_tasks_on_account_id_and_assignee_id_and_completed_at  (account_id,assignee_id,completed_at)
#  index_crm_tasks_on_account_id_and_due_at                        (account_id,due_at)
#  index_crm_tasks_on_assignee_id                                  (assignee_id)
#  index_crm_tasks_on_contact_id                                   (contact_id)
#  index_crm_tasks_on_conversation_id                              (conversation_id)
#  index_crm_tasks_on_created_by_id                                (created_by_id)
#  index_crm_tasks_on_deal_id                                      (deal_id)
#  index_crm_tasks_pending_reminders                               (due_at,reminded_at) WHERE (completed_at IS NULL)
#
# A follow-up for a salesperson ("call the patient back tomorrow"), tied to a
# deal, a contact and/or a conversation. A task is open until completed_at is
# set; the scheduled reminder job alerts the assignee once when it falls due.
class CrmTask < ApplicationRecord
  include CommercialUpdateBroadcast
  belongs_to :account
  belongs_to :deal, optional: true
  belongs_to :contact, optional: true
  belongs_to :conversation, optional: true
  belongs_to :assignee, class_name: 'User', optional: true
  belongs_to :created_by, class_name: 'User', optional: true

  validates :title, presence: true, length: { maximum: 255 }
  validates :description, length: { maximum: 5000 }
  validates :due_at, presence: true
  validate :associations_must_belong_to_account

  before_validation :inherit_contact_from_deal
  # Moving the due date (or reopening) re-arms the reminder for the new time.
  before_update :rearm_reminder, if: -> { will_save_change_to_due_at? || will_save_change_to_completed_at?(to: nil) }

  scope :open, -> { where(completed_at: nil) }
  scope :completed, -> { where.not(completed_at: nil) }
  scope :overdue, ->(now = Time.current) { open.where(due_at: ...now) }
  scope :ordered, -> { order(:due_at, :id) }
  scope :pending_reminders, lambda { |now = Time.current|
    joins(:account).merge(Account.active).open.where(reminded_at: nil).where(due_at: ..now).where.not(assignee_id: nil)
  }

  def completed?
    completed_at.present?
  end

  def overdue?(now = Time.current)
    !completed? && due_at < now
  end

  def complete!
    update!(completed_at: Time.current)
  end

  def reopen!
    update!(completed_at: nil)
  end

  private

  def commercial_change?
    destroyed? || saved_change_to_id? || saved_change_to_completed_at? || saved_change_to_due_at? || saved_change_to_title?
  end

  def inherit_contact_from_deal
    self.contact_id ||= deal&.contact_id
  end

  def rearm_reminder
    self.reminded_at = nil
  end

  def associations_must_belong_to_account
    [:deal, :contact, :conversation].each do |association|
      record = public_send(association)
      errors.add(association, 'must belong to the same account') if record && record.account_id != account_id
    end
    [:assignee, :created_by].each { |association| user_must_belong_to_account(association) }
  end

  def user_must_belong_to_account(association)
    user = public_send(association)
    return if user.nil? || account.nil? || account.users.exists?(id: user.id)

    errors.add(association, 'must belong to the same account')
  end
end
