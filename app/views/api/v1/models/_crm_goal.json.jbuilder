json.id crm_goal.id
json.user_id crm_goal.user_id
json.user crm_goal.user && { id: crm_goal.user.id, name: crm_goal.user.name }
json.period_start crm_goal.period_start.iso8601
json.target_value crm_goal.target_value.to_s
json.target_won_count crm_goal.target_won_count
