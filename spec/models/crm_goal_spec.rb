require 'rails_helper'

RSpec.describe CrmGoal, type: :model do
  let(:account) { create(:account) }

  it 'stores any date as the first day of its month' do
    goal = create(:crm_goal, account: account, period_start: Date.new(2026, 12, 17))

    expect(goal.period_start).to eq(Date.new(2026, 12, 1))
  end

  it 'allows one team goal and one goal per salesperson each month' do
    agent = create(:user, account: account)
    create(:crm_goal, account: account)
    create(:crm_goal, account: account, user: agent)

    expect(build(:crm_goal, account: account)).not_to be_valid
    expect(build(:crm_goal, account: account, user: agent)).not_to be_valid
    expect(build(:crm_goal, account: account, user: agent, period_start: 1.month.from_now)).to be_valid
  end

  it 'rejects a salesperson from another account and negative targets' do
    goal = build(:crm_goal, account: account, user: create(:user), target_value: -1, target_won_count: -1)

    expect(goal).not_to be_valid
    expect(goal.errors.attribute_names).to include(:user, :target_value, :target_won_count)
  end
end
