module ContactOutreach
  extend ActiveSupport::Concern

  included do
    has_one :communication_preference, class_name: 'ContactCommunicationPreference', dependent: :delete
    has_many :consent_events, class_name: 'ContactConsentEvent', dependent: :delete_all
    has_many :outreach_dispatches, dependent: :delete_all
  end
end
