module Concerns::ProposalsFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_proposals_feature_enabled
  end

  private

  def ensure_proposals_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('proposals')
  end
end
