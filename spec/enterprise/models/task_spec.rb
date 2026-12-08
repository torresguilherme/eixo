require 'rails_helper'

RSpec.describe Task do
  let(:account) { create(:account) }

  describe 'validations' do
    it 'is valid with an account and a title' do
      expect(build(:task, account: account)).to be_valid
    end

    it 'requires a title' do
      task = build(:task, account: account, title: nil)

      expect(task).not_to be_valid
      expect(task.errors[:title]).to be_present
    end

    it 'requires the deal to belong to the same account' do
      task = build(:task, account: account, deal: create(:deal))

      expect(task).not_to be_valid
      expect(task.errors[:deal]).to be_present
    end

    it 'requires the assignee to be a member of the account' do
      task = build(:task, account: account, assignee: create(:user))

      expect(task).not_to be_valid
      expect(task.errors[:assignee]).to be_present
    end

    it 'accepts an assignee who belongs to the account' do
      task = build(:task, account: account, assignee: create(:user, account: account))

      expect(task).to be_valid
    end
  end

  describe 'completed_at' do
    it 'stamps the moment a task is completed' do
      task = create(:task, account: account)

      task.update!(status: :done)

      expect(task.reload.completed_at).to be_present
    end

    it 'clears the moment when the task is reopened' do
      task = create(:task, :done, account: account)

      task.update!(status: :open)

      expect(task.reload.completed_at).to be_nil
    end
  end
end
