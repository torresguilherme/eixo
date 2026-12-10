json.meta do
  json.count @tasks_count
  json.current_page @current_page
  # Feeds the sidebar badge: the signed-in user's open tasks that need attention.
  json.mine_overdue @my_open_tasks.overdue.count
  json.mine_due_today @my_open_tasks.where(due_at: Time.zone.today.all_day).where(due_at: Time.current..).count
end

json.payload do
  json.array! @crm_tasks do |crm_task|
    json.partial! 'api/v1/models/crm_task', formats: [:json], crm_task: crm_task
  end
end
