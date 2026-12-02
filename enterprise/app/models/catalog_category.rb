class CatalogCategory < ApplicationRecord
  belongs_to :account
  has_many :catalog_products, dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }

  scope :ordered, -> { order(:position, :name) }
  scope :active, -> { where(active: true) }
end
