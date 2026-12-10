require 'rails_helper'

RSpec.describe CrmTask, type: :model do
  let(:account) { create(:account) }

  describe 'validations' do
    it 'requires a title and a due date' do
      task = build(:crm_task, account: account, title: nil, due_at: nil)

      expect(task).not_to be_valid
      expect(task.errors[:title]).to be_present
      expect(task.errors[:due_at]).to be_present
    end

    it 'rejects a deal, contact or assignee from another account' do
      task = build(:crm_task, account: account, deal: create(:deal), contact: create(:contact), assignee: create(:user))

      expect(task).not_to be_valid
      expect(task.errors.attribute_names).to include(:deal, :contact, :assignee)
    end
  end

  it 'takes the contact of its deal when none is given' do
    deal = create(:deal, account: account, with_contact: true)

    expect(create(:crm_task, account: account, deal: deal).contact).to eq(deal.contact)
  end

  describe 'reminder' do
    let(:task) { create(:crm_task, account: account, reminded_at: 1.hour.ago) }

    it 're-arms when the due date moves' do
      task.update!(due_at: 2.days.from_now)

      expect(task.reminded_at).to be_nil
    end

    it 're-arms when a completed task is reopened' do
      task.complete!
      task.update_column(:reminded_at, 1.hour.ago) # rubocop:disable Rails/SkipsModelValidations
      task.reopen!

      expect(task.reminded_at).to be_nil
    end

    it 'keeps the reminder mark on other edits' do
      task.update!(title: 'Renamed')

      expect(task.reminded_at).to be_present
    end
  end

  describe 'scopes' do
    let(:agent) { create(:user, account: account) }
    let!(:due) { create(:crm_task, account: account, assignee: agent, due_at: 5.minutes.ago) }
    let!(:later) { create(:crm_task, account: account, assignee: agent, due_at: 1.day.from_now) }
    let!(:done) { create(:crm_task, account: account, assignee: agent, due_at: 1.hour.ago, completed_at: Time.current) }

    it 'lists open overdue tasks' do
      expect(described_class.overdue).to contain_exactly(due)
    end

    it 'lists due, unreminded, assigned tasks for the reminder job' do
      create(:crm_task, account: account, due_at: 5.minutes.ago)

      expect(described_class.pending_reminders).to contain_exactly(due)
      expect(later).not_to be_overdue
      expect(done).to be_completed
    end
  end

  it 'keeps the tasks of a deleted agent, unassigned' do
    agent = create(:user, account: account)
    task = create(:crm_task, account: account, assignee: agent, created_by: agent, due_at: 1.hour.from_now)

    agent.destroy!

    expect(task.reload).to have_attributes(assignee_id: nil, created_by_id: nil)
  end
end
