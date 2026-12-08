# == Schema Information
#
# Table name: proposals
#
#  id                   :bigint           not null, primary key
#  accepted_at          :datetime
#  currency             :string
#  discount_type        :integer          default("percentage"), not null
#  discount_value       :decimal(14, 2)   default(0.0), not null
#  notes                :text
#  number               :string           not null
#  public_token         :string
#  rejected_at          :datetime
#  sent_at              :datetime
#  status               :integer          default("draft"), not null
#  subtotal             :decimal(14, 2)   default(0.0), not null
#  terms                :text
#  title                :string           not null
#  total                :decimal(14, 2)   default(0.0), not null
#  valid_until          :date
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  contact_id           :bigint
#  created_by_id        :bigint
#  deal_id              :bigint
#  proposal_template_id :bigint
#
# Indexes
#
#  index_proposals_on_account_id                 (account_id)
#  index_proposals_on_account_id_and_contact_id  (account_id,contact_id)
#  index_proposals_on_account_id_and_number      (account_id,number) UNIQUE
#  index_proposals_on_account_id_and_status      (account_id,status)
#  index_proposals_on_contact_id                 (contact_id)
#  index_proposals_on_created_by_id              (created_by_id)
#  index_proposals_on_deal_id                    (deal_id)
#  index_proposals_on_proposal_template_id       (proposal_template_id)
#  index_proposals_on_public_token               (public_token) UNIQUE
#
class Proposal < ApplicationRecord
  STATUSES = { draft: 0, sent: 1, accepted: 2, rejected: 3, expired: 4 }.freeze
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

  scope :ordered, -> { order(created_at: :desc) }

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

  def validity_elapsed?
    valid_until.present? && valid_until < Date.current && !accepted? && !rejected?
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
    self.sent_at ||= now if sent?
    self.accepted_at ||= now if accepted?
    self.rejected_at ||= now if rejected?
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
