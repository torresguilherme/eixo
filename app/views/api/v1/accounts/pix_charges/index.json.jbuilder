json.meta do
  json.count @pix_charges_count
  json.current_page @current_page
end

json.payload do
  json.array! @pix_charges do |pix_charge|
    json.partial! 'api/v1/models/pix_charge', formats: [:json], pix_charge: pix_charge, include_finance: @include_finance
  end
end
