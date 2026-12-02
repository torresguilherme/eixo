module Concerns::CatalogFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_catalog_feature_enabled
  end

  private

  def ensure_catalog_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('catalog')
  end
end
