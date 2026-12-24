json.payload do
  json.partial! 'api/v1/accounts/catalog/commercial_rules/rule', formats: [:json], rule: @rule
  json.history @history do |revision|
    json.number revision.number
    json.status revision.status
    json.sentence sentence_of(revision, @products, @categories)
    json.created_at revision.created_at
    json.created_by revision.created_by&.name
    json.confirmed_at revision.confirmed_at
    json.confirmed_by revision.confirmed_by&.name
    json.published_at revision.published_at
    json.published_by revision.published_by&.name
    json.closed_at revision.closed_at
    json.closed_by revision.closed_by&.name
  end
end
