module Concerns::CalendarFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_calendar_feature_enabled
  end

  private

  def ensure_calendar_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('calendar')
  end
end
