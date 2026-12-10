json.id consultation.id
json.account_id consultation.account_id
json.contact_id consultation.contact_id
json.professional_id consultation.professional_id
json.created_by_id consultation.created_by_id
json.status consultation.status
json.scheduled_at consultation.scheduled_at&.iso8601
json.notes consultation.notes
json.created_at consultation.created_at.to_i
json.updated_at consultation.updated_at.to_i

json.contact do
  if consultation.contact
    json.id consultation.contact.id
    json.name consultation.contact.name
    json.email consultation.contact.email
    json.phone_number consultation.contact.phone_number
  end
end

json.professional do
  if consultation.professional
    json.id consultation.professional.id
    json.name consultation.professional.name
    json.available_name consultation.professional.available_name
    json.email consultation.professional.email
  end
end
