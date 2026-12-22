json.id resource.id
json.name resource.name
json.filter_type resource.filter_type
json.query resource.query
json.created_at resource.created_at
json.updated_at resource.updated_at
if resource.crm_view?
  json.shared resource.shared
  json.lock_version resource.lock_version
  json.editable resource.user_id == Current.user.id
end
