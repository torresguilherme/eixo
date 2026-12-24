module AccountCommercialRules
  extend ActiveSupport::Concern

  included do
    has_many :commercial_rules, dependent: :destroy_async
    has_many :commercial_rule_revisions, dependent: :destroy_async
    has_one :commercial_rule_book, dependent: :destroy_async
  end
end
