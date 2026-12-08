# == Schema Information
#
# Table name: catalog_categories
#
#  id                     :bigint           not null, primary key
#  active                 :boolean          default(TRUE), not null
#  catalog_products_count :integer          default(0), not null
#  description            :text
#  name                   :string           not null
#  position               :integer          default(0), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :bigint           not null
#
# Indexes
#
#  index_catalog_categories_on_account_id               (account_id)
#  index_catalog_categories_on_account_id_and_name      (account_id,name) UNIQUE
#  index_catalog_categories_on_account_id_and_position  (account_id,position)
#
class CatalogCategory < ApplicationRecord
  belongs_to :account
  has_many :catalog_products, dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }

  scope :ordered, -> { order(:position, :name) }
  scope :active, -> { where(active: true) }
end
