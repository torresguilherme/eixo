json.id webhook.id
json.name webhook.name
json.url webhook.url
json.account_id webhook.account_id
json.subscriptions webhook.subscriptions
json.secret webhook.secret
json.last_delivery_at webhook.last_delivery_at&.to_i
json.last_delivery_error webhook.last_delivery_error
if webhook.inbox_belongs_to_account?
  json.inbox do
    json.id webhook.inbox.id
    json.name webhook.inbox.name
  end
end
