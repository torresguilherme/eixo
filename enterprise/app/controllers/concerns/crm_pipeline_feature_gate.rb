module Concerns::CrmPipelineFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_crm_pipeline_feature_enabled
  end

  private

  def ensure_crm_pipeline_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('crm_pipeline')
  end
end
