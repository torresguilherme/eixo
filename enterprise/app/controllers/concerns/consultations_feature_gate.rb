module Concerns::ConsultationsFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_consultations_feature_enabled
  end

  private

  def ensure_consultations_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('consultations')
  end
end
