json.id task.id
json.account_id task.account_id
json.title task.title
json.notes task.notes
json.status task.status
json.due_at task.due_at&.to_i
json.completed_at task.completed_at&.to_i
json.created_at task.created_at.to_i
json.updated_at task.updated_at.to_i

json.deal_id task.deal_id
json.conversation_id task.conversation_id
json.assignee_id task.assignee_id
json.created_by_id task.created_by_id
json.automation_rule_id task.automation_rule_id

if task.assignee.present?
  json.assignee do
    json.partial! 'api/v1/models/deal_assignee', formats: [:json], assignee: task.assignee
  end
else
  json.assignee nil
end
