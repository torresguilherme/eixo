require 'rails_helper'

RSpec.describe ProposalDocumentPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:document) { create(:proposal_document, account: account) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :show?, :create?, :update? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, document) }
    end

    context 'when agent' do
      it { expect(policy).to permit(agent_context, document) }
    end
  end

  permissions :destroy? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, document) }
    end

    context 'when agent' do
      it { expect(policy).not_to permit(agent_context, document) }
    end
  end
end
