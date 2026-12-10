class ProposalDocument < ApplicationRecord
  KINDS = { generated: 0, contract: 1, receipt: 2, other: 3 }.freeze

  belongs_to :account
  belongs_to :proposal, optional: true
  belongs_to :proposal_template, optional: true
  belongs_to :contact, optional: true
  belongs_to :deal, optional: true

  has_one_attached :file

  enum :kind, KINDS, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validate :associations_must_belong_to_account

  scope :ordered, -> { order(created_at: :desc) }

  private

  def associations_must_belong_to_account
    [proposal, proposal_template, contact, deal].each do |record|
      next if record.nil? || account_id.nil? || record.account_id == account_id

      errors.add(:base, "#{record.class.model_name.human} must belong to the same account")
    end
  end
end
