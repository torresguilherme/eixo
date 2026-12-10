json.id proposal.id
json.account_id proposal.account_id
json.contact_id proposal.contact_id
json.deal_id proposal.deal_id
json.created_by_id proposal.created_by_id
json.title proposal.title
json.number proposal.number
json.status proposal.status
json.currency proposal.currency
json.valid_until proposal.valid_until
json.subtotal proposal.subtotal.to_f
json.total proposal.total.to_f
json.public_token proposal.public_token
json.public_path proposal.public_path
json.validity_elapsed proposal.validity_elapsed?
json.sent_at proposal.sent_at&.to_i
json.accepted_at proposal.accepted_at&.to_i
json.rejected_at proposal.rejected_at&.to_i
json.created_at proposal.created_at.to_i
json.updated_at proposal.updated_at.to_i

json.contact do
  if proposal.contact
    json.id proposal.contact.id
    json.name proposal.contact.name
    json.email proposal.contact.email
    json.phone_number proposal.contact.phone_number
  end
end

json.deal do
  if proposal.deal
    json.id proposal.deal.id
    json.name proposal.deal.name
  end
end

json.created_by do
  if proposal.created_by
    json.id proposal.created_by.id
    json.name proposal.created_by.name
  end
end
