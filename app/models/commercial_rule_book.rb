# The number of the account's published conditions. Publishing locks the row and moves the number;
# sending a price locks it for sharing (CommercialRules::Book.hold), so neither happens in the middle of the other.
class CommercialRuleBook < ApplicationRecord
  belongs_to :account

  def self.for(account)
    find_by(account_id: account.id) || create_or_find_by!(account_id: account.id)
  end
end
