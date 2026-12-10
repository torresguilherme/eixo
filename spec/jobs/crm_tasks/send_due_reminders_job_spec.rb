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
end
