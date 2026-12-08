# == Schema Information
#
# Table name: proposal_items
#
#  id                 :bigint           not null, primary key
#  description        :text
#  discount           :decimal(14, 2)   default(0.0), not null
#  name               :string           not null
#  position           :integer          default(0), not null
#  quantity           :decimal(14, 3)   default(1.0), not null
#  total              :decimal(14, 2)   default(0.0), not null
#  unit_price         :decimal(14, 2)   default(0.0), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  catalog_product_id :bigint
#  proposal_id        :bigint           not null
#
# Indexes
#
#  index_proposal_items_on_account_id                  (account_id)
#  index_proposal_items_on_account_id_and_proposal_id  (account_id,proposal_id)
#  index_proposal_items_on_catalog_product_id          (catalog_product_id)
#  index_proposal_items_on_proposal_id                 (proposal_id)
#  index_proposal_items_on_proposal_id_and_position    (proposal_id,position)
#
class ProposalItem < ApplicationRecord
  belongs_to :account
  belongs_to :proposal, inverse_of: :proposal_items
  belongs_to :catalog_product, optional: true

  validates :name, presence: true, length: { maximum: 255 }
  validates :quantity, numericality: { greater_than: 0 }
  validates :unit_price, :discount, numericality: { greater_than_or_equal_to: 0 }
  validate :catalog_product_must_belong_to_account

  before_validation :sync_account
  before_validation :compute_total

  # Direct edits to an item (outside the proposal nested save) must still keep
  # the parent totals in sync.
  after_commit :refresh_proposal_totals, on: %i[create update destroy]

  def line_total
    gross = (quantity || 0).to_d * (unit_price || 0).to_d
    [gross - (discount || 0).to_d, 0.to_d].max
  end

  private

  def sync_account
    self.account_id ||= proposal&.account_id
  end

  def compute_total
    self.total = line_total
  end

  def catalog_product_must_belong_to_account
    return if catalog_product.nil? || account_id.nil? || catalog_product.account_id == account_id

    errors.add(:base, "#{CatalogProduct.model_name.human} must belong to the same account")
  end

  def refresh_proposal_totals
    Proposal.find_by(id: proposal_id)&.recalculate_totals!
  end
end
