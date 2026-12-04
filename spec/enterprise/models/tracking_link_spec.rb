require 'rails_helper'

RSpec.describe TrackingLink, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:tracking_campaign).optional }
    it { is_expected.to have_many(:tracking_clicks).dependent(:destroy_async) }
  end

  describe 'slug generation' do
    it 'derives a slug from the name' do
      link = create(:tracking_link, name: 'Meta Ads Leilão')

      expect(link.slug).to eq('meta-ads-leilao')
    end

    it 'appends a suffix when the slug is taken' do
      create(:tracking_link, name: 'Promoção')

      link = create(:tracking_link, name: 'Promoção')

      expect(link.slug).to eq('promocao-2')
    end
  end

  describe '.create_with_unique_slug!' do
    let(:account) { create(:account) }

    it 'retries with a fresh slug when a concurrent request takes the generated slug' do
      attempts = 0
      allow(described_class).to receive(:create!).and_wrap_original do |original, attributes|
        attempts += 1
        raise ActiveRecord::RecordNotUnique if attempts == 1

        original.call(attributes)
      end

      link = described_class.create_with_unique_slug!(name: 'Campanha', account: account)

      expect(link).to be_persisted
      expect(link.slug).to eq('campanha')
      expect(attempts).to eq(2)
    end

    it 'does not retry when the client supplied an explicit slug' do
      allow(described_class).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique)

      expect do
        described_class.create_with_unique_slug!(name: 'Campanha', slug: 'meu-slug', account: account)
      end.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe 'validations' do
    it 'rejects a campaign from another account' do
      account = create(:account)
      campaign = create(:tracking_campaign)

      link = build(:tracking_link, account: account, tracking_campaign: campaign)

      expect(link).not_to be_valid
      expect(link.errors[:tracking_campaign]).to be_present
    end

    it 'requires an investment greater than or equal to zero' do
      expect(build(:tracking_link, investment: -1)).not_to be_valid
    end
  end

  describe '#redirect_path' do
    it 'points to the public redirect route' do
      link = build(:tracking_link, slug: 'abc123')

      expect(link.redirect_path).to eq('/r/abc123')
    end
  end
end
