json.payload do
  # Only the fields the model could support are present; the frontend fills those and leaves the
  # rest untouched. A date is rendered as an ISO string so the form's date input accepts it.
  json.suggestions do
    json.value @suggestions[:value].to_f if @suggestions.key?(:value)
    json.expected_close_date @suggestions[:expected_close_date]&.iso8601 if @suggestions.key?(:expected_close_date)
    json.probability @suggestions[:probability] if @suggestions.key?(:probability)
    json.source @suggestions[:source] if @suggestions.key?(:source)
  end
end
