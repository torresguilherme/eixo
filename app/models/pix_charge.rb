class PixCharge < ApplicationRecord
  include CommercialUpdateBroadcast
  include CanonicalMoney

  canonical_money :amount

  # Who said the money arrived: the payment provider's signed notification or a person.
  CONFIRMATION_SOURCES = %w[provider manual].freeze

  STATUSES = { pending: 0, paid: 1, expired: 2, canceled: 3 }.freeze
  TXID_FORMAT = /\A[A-Za-z0-9]{1,25}\z/

  belongs_to :account
  belongs_to :contact, optional: true
  belongs_to :deal, optional: true
  belongs_to :proposal, optional: true
  belongs_to :created_by, class_name: 'User', optional: true

  has_one :finance_transaction, dependent: :nullify

  enum :status, STATUSES, validate: true

  # A charge without a positive amount would generate an EMV code with no
  # amount field, letting the payer choose any value, so it is rejected.
  validates :amount, numericality: { greater_than: 0 }
  validates :pix_key, presence: true, length: { maximum: 255 }
  validates :receiver_name, presence: true, length: { maximum: 25 }
  validates :receiver_city, presence: true, length: { maximum: 15 }
  validates :description, length: { maximum: 255 }, allow_blank: true
  validates :public_token, presence: true, uniqueness: true
  validates :txid, format: { with: TXID_FORMAT }, allow_blank: true
  validates :txid, uniqueness: { scope: :account_id, case_sensitive: false }, allow_blank: true
  validate :associations_must_belong_to_account
  validate :proposal_matches_deal, if: -> { will_save_change_to_proposal_id? || will_save_change_to_deal_id? }
  validate :recorded_receipt_must_match, on: :update
  validates :confirmation_source, inclusion: { in: CONFIRMATION_SOURCES }, allow_nil: true

  before_validation :assign_public_token, on: :create
  before_validation :assign_webhook_token, on: :create
  before_validation :normalize_txid
  before_validation :inherit_receiver_from_account
  before_save :record_paid_at
  before_destroy :keep_paid_charge
  # Recording the income after the payment is committed keeps a finance problem
  # (for example no financial account set up yet) from rolling back the payment
  # the payer already made.
  after_commit :handle_payment, on: %i[create update], if: :just_paid?

  scope :ordered, -> { order(created_at: :desc) }
  scope :payable, -> { pending.where(expires_at: nil).or(pending.where(expires_at: Time.current..)) }
  scope :unreconciled, lambda {
    linked_entry = FinanceTransaction.where(FinanceTransaction.arel_table[:pix_charge_id].eq(arel_table[:id]))
    paid.where(linked_entry.arel.exists.not)
  }

  # What was returned to the payers of these charges.
  def self.refunded_amount
    receipts = FinanceTransaction.where(pix_charge_id: reselect(:id).unscope(:order))
    FinanceTransaction.paid.where(reversal_of_id: receipts.select(:id)).sum(:amount)
  end

  def public_path
    "/pix/#{public_token}"
  end

  def commercial_deal
    deal || proposal&.deal
  end

  # Endpoint a payment provider (or an account automation) calls to confirm the
  # charge without exposing the payer-facing public link.
  def webhook_path
    "/webhooks/pix/#{webhook_token}"
  end

  # Idempotently records the payment. Only a pending charge can be confirmed: a
  # charge that was canceled or already expired is terminal, so a late or
  # replayed webhook cannot resurrect it and book phantom income. A repeated
  # callback for an already paid charge keeps the original paid_at.
  def confirm_payment!(end_to_end_id: nil)
    with_lock do
      update!(status: :paid, confirmation_source: 'provider', end_to_end_id: end_to_end_id) if pending?
    end
  end

  # EMV BR Code (Pix copia-e-cola) built from the stored receiver and amount.
  def br_code
    Pix::BrCode.new(
      receiver: Pix::BrCode::Receiver.new(key: pix_key, name: receiver_name, city: receiver_city),
      amount: amount,
      txid: txid.presence,
      description: description.presence
    ).payload
  end

  def overdue?
    expires_at.present? && expires_at < Time.current && !paid? && !canceled?
  end

  private

  def commercial_change?
    destroyed? || (!just_paid? && (saved_change_to_status? || saved_change_to_id?))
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

  def assign_webhook_token
    self.webhook_token = generate_unique_webhook_token if webhook_token.blank?
  end

  def generate_unique_webhook_token
    loop do
      candidate = SecureRandom.urlsafe_base64(16)
      return candidate unless self.class.exists?(webhook_token: candidate)
    end
  end

  # Blank receiver fields fall back to the account-level receiver, which only
  # administrators can change. This keeps the payment destination under
  # administrative control instead of letting any member set it per charge.
  def inherit_receiver_from_account
    return if account.nil?

    self.pix_key = account.pix_key if pix_key.blank?
    self.receiver_name = account.pix_receiver_name if receiver_name.blank?
    self.receiver_city = account.pix_receiver_city if receiver_city.blank?
  end

  # Blank txids must be stored as nil so the unique index treats them as absent;
  # an empty string would raise RecordNotUnique on the second blank charge.
  def normalize_txid
    self.txid = txid.presence
  end

  def record_paid_at
    self.paid_at = paid? ? (paid_at || Time.current) : nil
    self.confirmation_source = nil unless paid?
    self.confirmation_source ||= 'manual' if paid? && will_save_change_to_status?
  end

  # Deleting a paid charge would turn its receipt into an ordinary entry, free to edit.
  def keep_paid_charge
    return if !paid? || account.nil?

    errors.add(:base, I18n.t('pix.paid_not_deletable'))
    throw :abort
  end

  # True only on the save that turns the charge paid, so later edits to a paid
  # charge do not append a second income entry.
  def just_paid?
    paid? && saved_change_to_paid_at? && paid_at_before_last_save.nil?
  end

  def handle_payment
    # Announce the payment before recording income reloads the charge under a lock.
    broadcast_commercial_update
    Finance::RecordPixIncome.new(pix_charge: self).perform
    target = commercial_deal
    CrmPipeline::Deals::FollowMoneyService.new(deal: target, event: :pix_paid).perform if target
  end

  def associations_must_belong_to_account
    [contact, deal, proposal].each { |record| validate_belongs_to_account(record) }
    validate_creator_belongs_to_account
  end

  def proposal_matches_deal
    return if proposal&.deal_id.blank? || deal_id.blank? || proposal.deal_id == deal_id

    errors.add(:proposal, :invalid)
  end

  def recorded_receipt_must_match
    return unless %w[amount status deal_id proposal_id contact_id].any? { |field| will_save_change_to_attribute?(field) }

    confirmed_by_provider = status_in_database == 'paid' && confirmation_source_in_database == 'provider'
    return unless finance_transaction || confirmed_by_provider

    errors.add(:base, I18n.t('pix.receipt_already_recorded'))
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
