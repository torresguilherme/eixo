json.meta do
  json.count @consultations_count
  json.current_page @current_page
end

json.payload do
  json.array! @consultations do |consultation|
    json.partial! 'api/v1/models/consultation', formats: [:json], consultation: consultation
  end
end
