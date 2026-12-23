require 'rails_helper'

RSpec.describe FinanceTransactionPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:transaction) { create(:finance_transaction, account: account) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  def grant(*names)
    agent_context[:account_user].update!(finance_permissions: names)
  end

  # Which single permission is enough to save the values assigned to the entry.
  def allowed_with
    %w[finance_manage finance_confirm finance_correct].select do |name|
      grant(name)
      policy.new(agent_context, transaction).save_changes?
    end
  end

  permissions :index?, :show?, :summary?, :history?, :export?, :create?, :update?, :destroy?, :refund?, :reconcile? do
    it { expect(policy).to permit(administrator_context, transaction) }
    it { expect(policy).not_to permit(agent_context, transaction) }
  end

  permissions :index?, :show?, :summary?, :history? do
    it 'opens with any Finance permission' do
      grant('finance_export')
      expect(policy).to permit(agent_context, transaction)
    end
  end

  permissions :create?, :destroy? do
    it 'needs finance_manage' do
      grant('finance_view', 'finance_confirm', 'finance_correct', 'finance_export')
      expect(policy).not_to permit(agent_context, transaction)
      grant('finance_manage')
      expect(policy).to permit(agent_context, transaction)
    end
  end

  permissions :refund? do
    it 'needs finance_correct' do
      grant('finance_view', 'finance_manage', 'finance_confirm', 'finance_export')
      expect(policy).not_to permit(agent_context, transaction)
      grant('finance_correct')
      expect(policy).to permit(agent_context, transaction)
    end
  end

  describe '#save_changes?' do
    it 'asks for finance_manage to edit a planned entry' do
      transaction.assign_attributes(amount: 50, description: 'Outro')
      expect(allowed_with).to eq(%w[finance_manage])
    end

    it 'asks for finance_confirm to confirm it' do
      transaction.assign_attributes(status: 'paid', paid_on: '2026-01-10')
      expect(allowed_with).to eq(%w[finance_confirm])
    end

    it 'asks for both to change the amount while confirming' do
      transaction.assign_attributes(status: 'paid', amount: 1)
      expect(allowed_with).to be_empty
      grant('finance_manage', 'finance_confirm')
      expect(policy.new(agent_context, transaction)).to be_save_changes
    end

    it 'asks for finance_correct to change or cancel a confirmed entry' do
      transaction.update!(status: 'paid')
      transaction.assign_attributes(amount: 1)
      expect(allowed_with).to eq(%w[finance_correct])
      transaction.restore_attributes
      transaction.assign_attributes(status: 'canceled')
      expect(allowed_with).to eq(%w[finance_correct])
    end
  end
end
