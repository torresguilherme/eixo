# Creates a follow-up task for an account. It is the single entry point both the
# task API and the deal automations go through, so account scoping, the optional
# assignee lookup and the automation trail are resolved in one place.
class CrmPipeline::Tasks::CreateService
  pattr_initialize [:account!, { deal: nil, conversation: nil, assignee_id: nil, created_by: nil,
                                 title: nil, notes: nil, due_at: nil }]

  def perform
    account.tasks.create!(
      deal: deal,
      conversation: conversation,
      assignee: resolve_assignee,
      created_by: created_by,
      automation_rule: current_automation_rule,
      title: title,
      notes: notes,
      due_at: due_at
    )
  end

  private

  # An automation runs without a user, so the assignee falls back to the deal
  # owner; an explicit assignee_id always wins.
  def resolve_assignee
    return account.users.find_by(id: assignee_id) if assignee_id.present?

    deal&.assignee
  end

  # Stamped by the deal automation action service while it runs a rule, so the
  # created task records which rule produced it.
  def current_automation_rule
    Current.executed_by if Current.executed_by.is_a?(AutomationRule)
  end
end
