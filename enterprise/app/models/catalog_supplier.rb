# == Schema Information
#
# Table name: catalog_suppliers
#
#  id                     :bigint           not null, primary key
#  active                 :boolean          default(TRUE), not null
#  catalog_products_count :integer          default(0), not null
#  document               :string
#  email                  :string
#  name                   :string           not null
#  notes                  :text
#  phone                  :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :bigint           not null
#
# Indexes
#
#  index_catalog_suppliers_on_account_id             (account_id)
#  index_catalog_suppliers_on_account_id_and_active  (account_id,active)
#  index_catalog_suppliers_on_account_id_and_name    (account_id,name) UNIQUE
#
class CatalogSupplier < ApplicationRecord
  belongs_to :account
  has_many :catalog_products, dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }

  scope :ordered, -> { order(:name) }
  scope :active, -> { where(active: true) }
end
