json.id pix_charge.id
json.account_id pix_charge.account_id
json.contact_id pix_charge.contact_id
json.deal_id pix_charge.deal_id
json.proposal_id pix_charge.proposal_id
json.created_by_id pix_charge.created_by_id
json.description pix_charge.description
json.amount pix_charge.amount.to_f
json.status pix_charge.status
json.pix_key pix_charge.pix_key
json.receiver_name pix_charge.receiver_name
json.receiver_city pix_charge.receiver_city
json.txid pix_charge.txid
json.expires_at pix_charge.expires_at&.to_i
json.paid_at pix_charge.paid_at&.to_i
json.confirmation_source pix_charge.confirmation_source
json.finance_transaction_id pix_charge.finance_transaction&.id if local_assigns[:include_finance] && pix_charge.paid?
json.public_token pix_charge.public_token
json.public_path pix_charge.public_path
# The webhook token confirms a payment, so it is returned only where the UI
# needs it (the charge detail page), never in the list endpoints.
if local_assigns.fetch(:include_webhook, false)
  json.webhook_token pix_charge.webhook_token
  json.webhook_path pix_charge.webhook_path
end
json.br_code pix_charge.br_code
json.overdue pix_charge.overdue?
json.created_at pix_charge.created_at.to_i
json.updated_at pix_charge.updated_at.to_i

json.contact do
  if pix_charge.contact
    json.id pix_charge.contact.id
    json.name pix_charge.contact.name
    json.email pix_charge.contact.email
    json.phone_number pix_charge.contact.phone_number
  end
end

json.deal do
  if pix_charge.deal
    json.id pix_charge.deal.id
    json.name pix_charge.deal.name
  end
end

json.proposal do
  if pix_charge.proposal
    json.id pix_charge.proposal.id
    json.title pix_charge.proposal.title
    json.number pix_charge.proposal.number
  end
end
