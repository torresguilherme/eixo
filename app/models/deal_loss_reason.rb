# == Schema Information
#
# Table name: deal_loss_reasons
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  position   :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#
# Indexes
#
#  index_deal_loss_reasons_on_account_id           (account_id)
#  index_deal_loss_reasons_on_account_id_and_name  (account_id,name) UNIQUE
#
class DealLossReason < ApplicationRecord
  belongs_to :account
  has_many :deals, dependent: :nullify, foreign_key: :lost_reason_id, inverse_of: :lost_reason

  validates :name,
            presence: true,
            length: { maximum: 255 },
            uniqueness: { scope: :account_id, case_sensitive: false }
  validates :account, presence: true

  scope :ordered, -> { order(:position, :id) }

  # Creates the default reasons (in the current locale) for an account that has
  # none, so a deal can always be closed as lost.
  def self.seed_defaults(account)
    return if account.deal_loss_reasons.exists?

    Array(I18n.t('crm.default_loss_reasons')).each_with_index do |name, position|
      # create_or_find_by! keeps two concurrent first loads from failing on the unique index.
      account.deal_loss_reasons.create_or_find_by!(name: name) { |reason| reason.position = position }
    end
  end
end
