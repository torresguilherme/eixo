json.payload do
  json.partial! 'api/v1/models/pix_charge', formats: [:json], pix_charge: @pix_charge,
                                            include_webhook: Current.account_user.administrator?,
                                            include_finance: Current.account.feature_enabled?('finance')
end
