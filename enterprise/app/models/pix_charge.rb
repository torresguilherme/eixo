# == Schema Information
#
# Table name: pix_charges
#
#  id            :bigint           not null, primary key
#  amount        :decimal(14, 2)   default(0.0), not null
#  description   :string
#  expires_at    :datetime
#  paid_at       :datetime
#  pix_key       :string           not null
#  public_token  :string
#  receiver_city :string           not null
#  receiver_name :string           not null
#  status        :integer          default("pending"), not null
#  txid          :string
#  webhook_token :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  contact_id    :bigint
#  created_by_id :bigint
#  deal_id       :bigint
#  proposal_id   :bigint
#
# Indexes
#
#  index_pix_charges_on_account_id             (account_id)
#  index_pix_charges_on_account_id_and_status  (account_id,status)
#  index_pix_charges_on_account_id_and_txid    (account_id,txid) UNIQUE
#  index_pix_charges_on_contact_id             (contact_id)
#  index_pix_charges_on_created_by_id          (created_by_id)
#  index_pix_charges_on_deal_id                (deal_id)
#  index_pix_charges_on_proposal_id            (proposal_id)
#  index_pix_charges_on_public_token           (public_token) UNIQUE
#  index_pix_charges_on_webhook_token          (webhook_token) UNIQUE
#
class PixCharge < ApplicationRecord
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

  before_validation :assign_public_token, on: :create
  before_validation :assign_webhook_token, on: :create
  before_validation :normalize_txid
  before_validation :inherit_receiver_from_account
  before_save :record_paid_at
  # Recording the income after the payment is committed keeps a finance problem
  # (for example no financial account set up yet) from rolling back the payment
  # the payer already made.
  after_commit :record_finance_income, on: %i[create update], if: :just_paid?

  scope :ordered, -> { order(created_at: :desc) }

  def public_path
    "/pix/#{public_token}"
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
  def confirm_payment!
    return unless pending?

    update!(status: :paid)
  end

  # EMV BR Code (Pix copia-e-cola) built from the stored receiver and amount.
  def br_code
    Pix::BrCode.new(
      key: pix_key,
      name: receiver_name,
      city: receiver_city,
      amount: amount,
      txid: txid.presence,
      description: description.presence
    ).payload
  end

  def overdue?
    expires_at.present? && expires_at < Time.current && !paid? && !canceled?
  end

  private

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
  end

  # True only on the save that turns the charge paid, so later edits to a paid
  # charge do not append a second income entry.
  def just_paid?
    paid? && saved_change_to_paid_at? && paid_at_before_last_save.nil?
  end

  def record_finance_income
    Finance::RecordPixIncome.new(pix_charge: self).perform
  end

  def associations_must_belong_to_account
    [contact, deal, proposal].each { |record| validate_belongs_to_account(record) }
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
