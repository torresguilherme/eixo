module InboxOutreach
  extend ActiveSupport::Concern

  included do
    has_many :campaigns, dependent: :destroy_async
    has_one :outreach_policy, class_name: 'InboxOutreachPolicy', dependent: :delete
    has_many :outreach_dispatches, dependent: :delete_all
  end
end
