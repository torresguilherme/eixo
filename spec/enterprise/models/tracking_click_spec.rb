require 'rails_helper'

RSpec.describe TrackingClick, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:tracking_link).optional }
    it { is_expected.to belong_to(:contact).optional }
  end

  describe '.generate_ref' do
    it 'builds a unique ZF code' do
      expect(described_class.generate_ref).to match(/\AZF[A-HJ-NP-Z2-9]{5}\z/)
    end

    it 'avoids codes already in use' do
      existing = create(:tracking_click, ref: 'ZFAAAAB')
      # First attempt reproduces the taken code, the retry returns a new one.
      allow(SecureRandom).to receive(:random_number).and_return(0, 0, 0, 0, 1, 0, 0, 0, 0, 0)

      expect(described_class.generate_ref).to eq('ZFAAAAA')
    end
  end

  describe '#channel' do
    it 'classifies a click with a gclid as google_ads' do
      click = build(:tracking_click, source: 'newsletter', medium: 'email', gclid: 'abc')

      expect(click.channel).to eq('google_ads')
    end
  end
end
