# == Schema Information
#
# Table name: tasks
#
#  id                 :bigint           not null, primary key
#  completed_at       :datetime
#  due_at             :datetime
#  notes              :text
#  status             :integer          default("open"), not null
#  title              :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  assignee_id        :bigint
#  automation_rule_id :bigint
#  conversation_id    :bigint
#  created_by_id      :bigint
#  deal_id            :bigint
#
# Indexes
#
#  index_tasks_on_account_id                             (account_id)
#  index_tasks_on_account_id_and_assignee_id_and_status  (account_id,assignee_id,status)
#  index_tasks_on_account_id_and_due_at                  (account_id,due_at)
#  index_tasks_on_account_id_and_status                  (account_id,status)
#  index_tasks_on_assignee_id                            (assignee_id)
#  index_tasks_on_automation_rule_id                     (automation_rule_id)
#  index_tasks_on_conversation_id                        (conversation_id)
#  index_tasks_on_created_by_id                          (created_by_id)
#  index_tasks_on_deal_id                                (deal_id)
#
# A follow-up action for an agent, created by hand or by a CRM automation. It is
# always scoped to an account and optionally attached to the deal and/or the
# conversation that originated it.
class Task < ApplicationRecord
  STATUSES = { open: 0, done: 1, cancelled: 2 }.freeze

  belongs_to :account
  belongs_to :deal, optional: true
  belongs_to :conversation, optional: true
  belongs_to :assignee, class_name: 'User', optional: true
  belongs_to :created_by, class_name: 'User', optional: true
  belongs_to :automation_rule, optional: true

  enum :status, STATUSES, validate: true

  validates :title, presence: true, length: { maximum: 255 }
  validates :account, presence: true
  validate :associations_must_belong_to_account

  before_save :stamp_completed_at

  scope :open, -> { where(status: :open) }
  scope :ordered, -> { order(:due_at, :id) }

  private

  def associations_must_belong_to_account
    [:deal, :conversation, :automation_rule].each do |association|
      record = public_send(association)
      errors.add(association, 'must belong to the same account') if record && record.account_id != account_id
    end
    validate_user_belongs_to_account(:assignee)
    validate_user_belongs_to_account(:created_by)
  end

  def validate_user_belongs_to_account(association)
    record = public_send(association)
    return if record.nil? || account.nil? || account.users.exists?(id: record.id)

    errors.add(association, 'must belong to the same account')
  end

  # Keep completed_at in sync with the status: a done task carries the moment it
  # was completed, and any other status carries none.
  def stamp_completed_at
    self.completed_at = done? ? (completed_at || Time.current) : nil
  end
end
