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
  include CommercialUpdateBroadcast
  include Events::Types
  include CanonicalMoney

  canonical_money :value

  STATUSES = { open: 0, won: 1, lost: 2 }.freeze
  LIST_ORDERS = {
    'newest' => { created_at: :desc, id: :desc },
    'oldest' => { created_at: :asc, id: :asc }
  }.freeze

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
  has_many :proposals, dependent: :nullify
  has_many :proposal_documents, dependent: :nullify
  has_many :pix_charges, dependent: :nullify
  has_many :finance_transactions, dependent: :nullify
  has_many :calendar_events, dependent: :nullify
  has_many :crm_tasks, dependent: :destroy_async
  has_many :automation_flow_runs, dependent: :destroy_async

  def commercial_pix_charges
    charges = account.pix_charges
    charges.where(deal_id: id).or(charges.where(deal_id: nil, proposal_id: proposals.select(:id)))
  end

  enum :status, STATUSES, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validates :account, presence: true
  validates :value, numericality: { greater_than_or_equal_to: 0 }
  validates :probability,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100 },
            allow_nil: true
  validates :custom_attributes, crm_attribute_values: { model: :deal_attribute }, if: :will_save_change_to_custom_attributes?
  # Currencies feed Intl.NumberFormat on the client, so only ISO 4217 shaped
  # codes are accepted. Blank is allowed and falls back to the default currency.
  validates :currency, format: { with: /\A[A-Z]{3}\z/ }, allow_blank: true
  validate :associations_must_belong_to_account
  validate :pipeline_stage_must_belong_to_pipeline
  validate :lost_reason_must_be_present_when_lost

  before_validation :normalize_currency
  # Every persisted change (create, edit, stage move, close, reopen) counts as
  # activity, so "last activity" stays meaningful for rotting-deal reporting.
  before_save :mark_last_activity
  # Ahead of the associations, which drop the link without a trace.
  before_destroy -> { FinanceTransaction.unlink!(self, :deal_id) }, prepend: true
  # Stage moves and closures are announced by DealStageChange, which knows the
  # stage the deal came from; these cover creation and every other edit.
  after_create_commit :dispatch_create_event
  after_update_commit :dispatch_update_event

  scope :ordered, -> { order(:position, :id) }
  scope :ordered_for_list, ->(sort) { reorder(LIST_ORDERS.fetch(sort)) }

  # With the account's "each agent sees their own deals" option on, agents see
  # the deals assigned to them plus the unassigned ones (so new leads are never
  # hidden from everybody); administrators always see everything.
  def self.visible_to(account_user)
    return all if account_user.nil? || account_user.administrator?
    return all unless account_user.account.crm_deals_visibility == 'own'

    where(assignee_id: [account_user.user_id, nil])
  end

  def webhook_data
    {
      id: id,
      name: name,
      value: value.to_s,
      currency: currency,
      status: status,
      probability: probability,
      expected_close_date: expected_close_date,
      source: source,
      custom_attributes: custom_attributes,
      lost_reason: lost_reason&.name,
      loss_note: loss_note,
      created_at: created_at,
      updated_at: updated_at
    }.merge(webhook_associations)
  end

  def webhook_associations
    {
      pipeline: { id: pipeline_id, name: pipeline&.name },
      pipeline_stage: { id: pipeline_stage_id, name: pipeline_stage&.name },
      contact: contact&.webhook_data,
      assignee: assignee && { id: assignee.id, name: assignee.name, email: assignee.email },
      account: account.webhook_data
    }
  end

  private

  def commercial_change?
    destroyed? || saved_change_to_id? || saved_change_to_pipeline_stage_id? || saved_change_to_status? ||
      saved_change_to_value? || saved_change_to_assignee_id? || saved_change_to_name?
  end

  def normalize_currency
    self.currency = currency.strip.upcase if currency.is_a?(String)
    self.currency = nil if currency.blank?
  end

  def mark_last_activity
    self.last_activity_at = Time.current
  end

  def dispatch_create_event
    Rails.configuration.dispatcher.dispatch(DEAL_CREATED, Time.zone.now, deal: self, performed_by: Current.executed_by)
  end

  # last_activity_at changes on every save, so it alone is not an update worth
  # announcing. Stage and status only change through the move, close and reopen
  # services, whose DealStageChange row already announces deal_stage_changed,
  # deal_won or deal_lost, so those saves do not also send deal_updated.
  def dispatch_update_event
    changed_attributes = previous_changes.except('updated_at', 'last_activity_at')
    return if changed_attributes.blank?
    return if changed_attributes.key?('pipeline_stage_id') || changed_attributes.key?('status')

    Rails.configuration.dispatcher.dispatch(DEAL_UPDATED, Time.zone.now, deal: self, changed_attributes: changed_attributes,
                                                                         performed_by: Current.executed_by)
  end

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
end
