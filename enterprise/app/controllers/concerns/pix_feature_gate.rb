module Concerns::PixFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_pix_feature_enabled
  end

  private

  def ensure_pix_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('pix')
  end
end
