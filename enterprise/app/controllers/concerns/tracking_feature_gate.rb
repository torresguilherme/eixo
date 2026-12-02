module Concerns::TrackingFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_tracking_feature_enabled
  end

  private

  def ensure_tracking_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('tracking')
  end
end
