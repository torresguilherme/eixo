class PixCharge < ApplicationRecord
  STATUSES = { pending: 0, paid: 1, expired: 2, canceled: 3 }.freeze
  TXID_FORMAT = /\A[A-Za-z0-9]{1,25}\z/

  belongs_to :account
  belongs_to :contact, optional: true
  belongs_to :deal, optional: true
  belongs_to :proposal, optional: true
  belongs_to :created_by, class_name: 'User', optional: true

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
  before_validation :normalize_txid
  before_save :record_paid_at

  scope :ordered, -> { order(created_at: :desc) }

  def public_path
    "/pix/#{public_token}"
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

  # Blank txids must be stored as nil so the unique index treats them as absent;
  # an empty string would raise RecordNotUnique on the second blank charge.
  def normalize_txid
    self.txid = txid.presence
  end

  def record_paid_at
    self.paid_at = paid? ? (paid_at || Time.current) : nil
  end

  def associations_must_belong_to_account
    [contact, deal, proposal].each do |record|
      next if record.nil? || account_id.nil? || record.account_id == account_id

      errors.add(:base, "#{record.class.model_name.human} must belong to the same account")
    end

    return if created_by.nil? || account.nil? || account.users.exists?(id: created_by.id)

    errors.add(:created_by, 'must belong to the same account')
  end
end
