require 'rails_helper'

RSpec.describe PixChargePolicy, type: :policy do
  subject(:policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:charge) { create(:pix_charge, account: account) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :show?, :create?, :update?, :receiver? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, charge) }
    end

    context 'when agent' do
      it { expect(policy).to permit(agent_context, charge) }
    end
  end

  permissions :destroy?, :update_receiver?, :webhook?, :rotate_webhook? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, charge) }
    end

    context 'when agent' do
      it { expect(policy).not_to permit(agent_context, charge) }
    end
  end
end
