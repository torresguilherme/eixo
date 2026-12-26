class Proposal < ApplicationRecord
  include CommercialUpdateBroadcast
  include CanonicalMoney

  canonical_money :discount_value

  STATUSES = { draft: 0, sent: 1, accepted: 2, rejected: 3, expired: 4, canceled: 5 }.freeze
  DISCOUNT_TYPES = { percentage: 0, fixed: 1 }.freeze
  CURRENCY_UNITS = { 'BRL' => 'R$', 'USD' => 'US$', 'EUR' => '€' }.freeze

  belongs_to :account
  belongs_to :contact, optional: true
  belongs_to :deal, optional: true
  belongs_to :proposal_template, optional: true
  belongs_to :created_by, class_name: 'User', optional: true

  has_many :proposal_items, -> { order(:position, :id) }, dependent: :destroy_async, inverse_of: :proposal
  has_many :proposal_documents, dependent: :nullify
  has_many :pix_charges, dependent: :nullify

  accepts_nested_attributes_for :proposal_items, allow_destroy: true, reject_if: :all_blank

  enum :status, STATUSES, validate: true
  enum :discount_type, DISCOUNT_TYPES, validate: true

  validates :title, presence: true, length: { maximum: 255 }
  validates :number, presence: true, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :public_token, presence: true, uniqueness: true
  validates :currency, format: { with: /\A[A-Z]{3}\z/ }, allow_blank: true
  validates :discount_value, numericality: { greater_than_or_equal_to: 0 }
  validate :associations_must_belong_to_account

  before_validation :assign_number, on: :create
  before_validation :assign_public_token, on: :create
  before_validation :normalize_currency
  before_validation :recalculate_totals
  before_save :record_status_timestamps
  after_commit :schedule_unanswered_flow, on: [:create, :update], if: :just_sent?
  after_commit :advance_deal_to_closing, on: [:create, :update], if: :just_accepted?

  scope :ordered, -> { order(created_at: :desc) }

  # Proposals follow the visibility of their deal; without a deal they are the team's.
  def self.visible_to(account_user)
    return all if account_user.nil? || account_user.administrator?

    where(deal_id: nil).or(where(deal_id: account_user.account.deals.visible_to(account_user).select(:id)))
  end

  # Human readable identifier shown in the dashboard and on the public page.
  def ref
    number
  end

  def public_path
    "/p/#{public_token}"
  end

  # Localized currency symbol used on the public page and in the PDF.
  def currency_unit
    CURRENCY_UNITS.fetch(currency.to_s.upcase, currency.to_s)
  end

  def awaiting_decision?
    draft? || sent?
  end

  def validity_elapsed?
    (awaiting_decision? || expired?) && valid_until.present? && valid_until < Date.current
  end

  def record_send!
    with_lock do
      update!(status: :sent) if draft? && !validity_elapsed?
    end
  end

  def record_recipient_decision!(decision)
    with_lock do
      update!(status: validity_elapsed? ? :expired : decision) if awaiting_decision?
    end
  end

  def discount_amount
    return 0.to_d unless discount_value.to_d.positive?

    amount = percentage? ? subtotal.to_d * discount_value.to_d / 100 : discount_value.to_d
    [amount, subtotal.to_d].min
  end

  # Totals are derived from the live items so the client always sees consistent
  # numbers, including items added or removed through nested attributes.
  def recalculate_totals
    live_items = proposal_items.reject(&:marked_for_destruction?)
    self.subtotal = live_items.sum(&:line_total).to_d
    self.total = [subtotal - discount_amount, 0.to_d].max
  end

  def recalculate_totals!
    recalculate_totals
    return unless persisted?
    return unless will_save_change_to_subtotal? || will_save_change_to_total?

    save!
  end

  private

  def commercial_change?
    destroyed? || saved_change_to_status? || saved_change_to_id? || saved_change_to_valid_until?
  end

  def assign_number
    self.number = generate_unique_number if number.blank?
  end

  def generate_unique_number
    loop do
      candidate = "ORC-#{Time.current.strftime('%Y%m%d')}-#{SecureRandom.random_number(10_000).to_s.rjust(4, '0')}"
      return candidate unless self.class.exists?(account_id: account_id, number: candidate)
    end
  end

  def assign_public_token
    self.public_token = generate_unique_public_token if public_token.blank?
  end

  def generate_unique_public_token
    loop do
      candidate = SecureRandom.urlsafe_base64(16)
      return candidate unless self.class.exists?(public_token: candidate)
    end
  end

  def normalize_currency
    self.currency = currency.strip.upcase if currency.is_a?(String)
    self.currency = nil if currency.blank?
  end

  def record_status_timestamps
    now = Time.current
    self.sent_at = now if sent? && will_save_change_to_status?
    self.accepted_at ||= now if accepted?
    self.rejected_at ||= now if rejected?
  end

  def just_sent?
    sent? && saved_change_to_status? && deal_id.present?
  end

  def just_accepted?
    accepted? && saved_change_to_status? && deal_id.present?
  end

  def advance_deal_to_closing
    CrmPipeline::Deals::FollowMoneyService.new(deal: deal, event: :proposal_accepted).perform
  end

  def schedule_unanswered_flow
    return unless account.feature_enabled?('proposals') && account.feature_enabled?('crm_pipeline')
    return unless deal&.open?
    return unless account.automation_flows.active.exists?(event_name: AutomationFlow::PROPOSAL_UNANSWERED)

    AutomationFlows::TriggerService.new(account: account, event_name: AutomationFlow::PROPOSAL_UNANSWERED, deal: deal, proposal: self).perform
  end

  def associations_must_belong_to_account
    [contact, deal, proposal_template].each { |record| validate_belongs_to_account(record) }
    validate_creator_belongs_to_account
  end

  def validate_belongs_to_account(record)
    return if record.nil? || account_id.nil? || record.account_id == account_id

    errors.add(:base, "#{record.class.model_name.human} must belong to the same account")
  end

  def validate_creator_belongs_to_account
    return if created_by.nil? || account.nil? || account.users.exists?(id: created_by.id)

    errors.add(:created_by, 'must belong to the same account')
  end
end
