require 'rails_helper'

RSpec.describe Crm::NicheSetupJob do
  let(:account) { create(:account) }

  it 'applies the niche preset to the account' do
    described_class.perform_now(account.id, 'real_estate')

    expect(account.reload.custom_attributes['niche']).to eq('real_estate')
  end

  it 'does nothing when the account no longer exists' do
    expect { described_class.perform_now(0, 'real_estate') }.not_to raise_error
  end
end
