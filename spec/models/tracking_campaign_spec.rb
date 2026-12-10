require 'rails_helper'

RSpec.describe TrackingCampaign, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:tracking_links).dependent(:nullify) }
    it { is_expected.to have_many(:tracking_touchpoints).dependent(:nullify) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_inclusion_of(:provider).in_array(described_class::PROVIDERS) }
    it { is_expected.to validate_inclusion_of(:status).in_array(described_class::STATUSES) }
    it { is_expected.to validate_inclusion_of(:objective).in_array(described_class::OBJECTIVES) }

    it 'rejects a duplicate name within the same account' do
      existing = create(:tracking_campaign)

      expect(build(:tracking_campaign, account: existing.account, name: existing.name.upcase)).not_to be_valid
    end

    it 'allows the same name across accounts' do
      existing = create(:tracking_campaign)

      expect(build(:tracking_campaign, name: existing.name)).to be_valid
    end
  end

  describe '#channel' do
    it 'classifies a paid google campaign as google_ads' do
      campaign = build(:tracking_campaign, utm_source: 'google', utm_medium: 'cpc')

      expect(campaign.channel).to eq('google_ads')
    end
  end
end
