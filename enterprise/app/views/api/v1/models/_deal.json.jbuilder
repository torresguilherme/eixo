json.id deal.id
json.account_id deal.account_id
json.name deal.name
json.value deal.value.to_f
json.currency deal.currency
json.probability deal.probability
json.expected_close_date deal.expected_close_date
json.status deal.status
json.loss_note deal.loss_note
json.position deal.position
json.source deal.source
json.custom_attributes deal.custom_attributes
json.ai_score deal.ai_score
json.ai_score_band deal.ai_score_band
json.ai_score_summary deal.ai_score_summary
json.ai_scored_at deal.ai_scored_at&.to_i
json.last_activity_at deal.last_activity_at&.to_i
json.created_at deal.created_at.to_i
json.updated_at deal.updated_at.to_i

json.pipeline_id deal.pipeline_id
json.pipeline_stage_id deal.pipeline_stage_id
json.contact_id deal.contact_id
json.company_id deal.company_id
json.assignee_id deal.assignee_id
json.lost_reason_id deal.lost_reason_id

json.pipeline do
  json.id deal.pipeline_id
  json.name deal.pipeline.name
end

json.pipeline_stage do
  json.partial! 'api/v1/models/pipeline_stage', formats: [:json], pipeline_stage: deal.pipeline_stage
end

# Compact, read-only copies of the related records so the CRM cards and detail
# panel can render names/avatars without an extra request per deal. The *_id
# fields above remain the contract for writes.
if deal.contact.present?
  json.contact do
    json.partial! 'api/v1/models/deal_contact', formats: [:json], contact: deal.contact
  end
else
  json.contact nil
end

if deal.company.present?
  json.company do
    json.partial! 'api/v1/models/deal_company', formats: [:json], company: deal.company
  end
else
  json.company nil
end

if deal.assignee.present?
  json.assignee do
    json.partial! 'api/v1/models/deal_assignee', formats: [:json], assignee: deal.assignee
  end
else
  json.assignee nil
end

if deal.lost_reason.present?
  json.lost_reason do
    json.partial! 'api/v1/models/deal_loss_reason', formats: [:json], lost_reason: deal.lost_reason
  end
else
  json.lost_reason nil
end
