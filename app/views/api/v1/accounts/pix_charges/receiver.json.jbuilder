json.payload do
  json.pix_key @account.pix_key
  json.receiver_name @account.pix_receiver_name
  json.receiver_city @account.pix_receiver_city
  json.configured @account.pix_key.present? && @account.pix_receiver_name.present? && @account.pix_receiver_city.present?
end
