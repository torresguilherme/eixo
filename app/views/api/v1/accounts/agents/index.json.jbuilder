json.array! @agents do |agent|
  json.partial! 'api/v1/models/agent', formats: [:json], resource: agent,
                                            include_finance_permissions: Current.account_user.administrator?
end
