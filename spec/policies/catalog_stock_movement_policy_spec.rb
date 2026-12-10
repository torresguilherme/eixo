require 'rails_helper'

RSpec.describe CatalogStockMovementPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:movement) { create(:catalog_stock_movement, catalog_product: create(:catalog_product, account: account)) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :show?, :create? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, movement) }
    end

    context 'when agent' do
      it { expect(policy).to permit(agent_context, movement) }
    end
  end

  permissions :destroy? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, movement) }
    end

    context 'when agent' do
      it { expect(policy).not_to permit(agent_context, movement) }
    end
  end
end
