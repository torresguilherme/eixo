require 'rails_helper'

RSpec.describe CrmTasks::SendDueRemindersJob do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }

  before { allow(ActionCableBroadcastJob).to receive(:perform_later) }

  it 'alerts the assignee once when a task falls due' do
    task = create(:crm_task, account: account, assignee: agent, due_at: 1.minute.ago, title: 'Ligar para Maria')

    2.times { described_class.perform_now }

    expect(ActionCableBroadcastJob).to have_received(:perform_later)
      .with([agent.pubsub_token], 'crm_task.due', hash_including(id: task.id, title: 'Ligar para Maria')).once
    expect(task.reload.reminded_at).to be_present
  end

  it 'leaves future, completed and unassigned tasks alone' do
    create(:crm_task, account: account, assignee: agent, due_at: 1.hour.from_now)
    create(:crm_task, account: account, assignee: agent, due_at: 1.hour.ago, completed_at: Time.current)
    create(:crm_task, account: account, due_at: 1.hour.ago)

    described_class.perform_now

    expect(ActionCableBroadcastJob).not_to have_received(:perform_later)
  end

  it 'skips a task whose assignee no longer exists and still alerts the others' do
    orphan = create(:crm_task, account: account, assignee: agent, due_at: 2.minutes.ago)
    orphan.update_column(:assignee_id, User.maximum(:id).to_i + 1) # rubocop:disable Rails/SkipsModelValidations
    task = create(:crm_task, account: account, assignee: agent, due_at: 1.minute.ago)

    described_class.perform_now

    expect(ActionCableBroadcastJob).to have_received(:perform_later).with([agent.pubsub_token], 'crm_task.due', hash_including(id: task.id))
    expect(orphan.reload.reminded_at).to be_nil
  end

  it 'does not claim a task that was moved to later after the batch was loaded' do
    task = create(:crm_task, account: account, assignee: agent, due_at: 1.minute.ago)
    # The batch was selected while the task was still due; it has moved since.
    allow(CrmTask).to receive(:pending_reminders).and_return(CrmTask.where(id: task.id))
    task.update!(due_at: 1.day.from_now)

    described_class.perform_now

    expect(ActionCableBroadcastJob).not_to have_received(:perform_later)
    expect(task.reload.reminded_at).to be_nil
  end
end
