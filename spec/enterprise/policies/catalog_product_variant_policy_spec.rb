require 'rails_helper'

RSpec.describe CatalogProductVariantPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:product) { create(:catalog_product, account: account) }
  let(:variant) { create(:catalog_product_variant, catalog_product: product) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :show? do
    it { expect(policy).to permit(administrator_context, variant) }
    it { expect(policy).to permit(agent_context, variant) }
  end

  permissions :create?, :update?, :destroy? do
    it { expect(policy).to permit(administrator_context, variant) }
    it { expect(policy).not_to permit(agent_context, variant) }
  end
end
