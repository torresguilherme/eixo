require 'rails_helper'

RSpec.describe TrackingTouchpoint, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:contact) }
    it { is_expected.to belong_to(:tracking_click).optional }
    it { is_expected.to belong_to(:tracking_campaign).optional }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:occurred_at) }
  end

  describe '#channel' do
    it 'classifies a facebook click id as meta_ads' do
      touchpoint = build(:tracking_touchpoint, source: '', medium: '', fbclid: 'fbc')

      expect(touchpoint.channel).to eq('meta_ads')
    end
  end
end
