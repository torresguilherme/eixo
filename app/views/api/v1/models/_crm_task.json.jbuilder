json.id crm_task.id
json.title crm_task.title
json.description crm_task.description
json.due_at crm_task.due_at.to_i
json.completed_at crm_task.completed_at&.to_i
json.overdue crm_task.overdue?
json.deal_id crm_task.deal_id
json.contact_id crm_task.contact_id
json.conversation_id crm_task.conversation_id
json.assignee_id crm_task.assignee_id
json.created_by_id crm_task.created_by_id
json.deal crm_task.deal && { id: crm_task.deal.id, name: crm_task.deal.name }
json.contact crm_task.contact && { id: crm_task.contact.id, name: crm_task.contact.name }
json.conversation crm_task.conversation && { id: crm_task.conversation.id, display_id: crm_task.conversation.display_id }
json.assignee crm_task.assignee && { id: crm_task.assignee.id, name: crm_task.assignee.name,
                                     thumbnail: crm_task.assignee.avatar_url }
json.created_at crm_task.created_at.to_i
