json.payload @changes do |change|
  json.id change.id
  json.action change.action
  json.changed_fields change.changed_fields
  json.reason change.reason
  json.user_id change.user_id
  json.created_at change.created_at.to_i
  json.user do
    if change.user
      json.id change.user.id
      json.name change.user.name
    else
      json.nil!
    end
  end
end
