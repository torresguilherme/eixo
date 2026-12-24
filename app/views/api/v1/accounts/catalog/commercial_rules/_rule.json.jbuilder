revision = rule.current
json.id rule.id
json.status revision.status
json.kind revision.kind
json.name revision.name
json.terms revision.terms
json.number revision.number
json.lock_version revision.lock_version
json.source revision.source.except('origin')
json.sentence sentence_of(revision, @products, @categories)
json.in_force rule.published.present?
json.published_sentence sentence_of(rule.published, @products, @categories) if rule.published && rule.published != revision
json.source_changed rule.published&.source&.dig('gone') == true
json.clashes @clashes[rule.id] || []
json.inactive_products((Array(revision.terms.dig('scope', 'products')) & @inactive).map { |id| @products[id] })
json.updated_at revision.updated_at
