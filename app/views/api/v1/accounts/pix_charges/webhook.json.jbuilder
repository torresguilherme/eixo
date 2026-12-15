json.payload do
  json.secret @account.pix_webhook_secret
  json.bacen_url @account.pix_bacen_webhook_url
end
