require 'rails_helper'

RSpec.describe Tracking::Channel do
  def classify(**attributes)
    described_class.classify(source: attributes.delete(:source), **attributes)
  end

  it 'detects paid Google traffic from the click id even without UTMs' do
    expect(classify(source: nil, gclid: 'abc')).to eq('google_ads')
  end

  it 'detects paid Google traffic from a paid medium' do
    expect(classify(source: 'google', medium: 'cpc')).to eq('google_ads')
  end

  it 'treats unpaid Google traffic as organic' do
    expect(classify(source: 'Google ')).to eq('google_organic')
  end

  it 'detects paid Meta traffic from the click id or a paid medium' do
    expect(classify(source: nil, fbclid: 'abc')).to eq('meta_ads')
    expect(classify(source: 'instagram', medium: 'paid_social')).to eq('meta_ads')
  end

  it 'names the organic social and video sources' do
    expect(classify(source: 'ig')).to eq('instagram')
    expect(classify(source: 'facebook')).to eq('facebook')
    expect(classify(source: 'tiktok')).to eq('tiktok')
    expect(classify(source: 'youtube')).to eq('youtube')
  end

  it 'gives the source precedence over the medium' do
    expect(classify(source: 'tiktok', medium: 'referral')).to eq('tiktok')
  end

  it 'detects referral, email and site traffic from the source or the medium' do
    expect(classify(source: 'indicacao')).to eq('referral')
    expect(classify(source: 'partner', medium: 'referral')).to eq('referral')
    expect(classify(source: 'newsletter', medium: 'email')).to eq('email')
    expect(classify(source: 'website')).to eq('site')
  end

  it 'falls back to other for unknown sources and direct without a source' do
    expect(classify(source: 'billboard')).to eq('other')
    expect(classify(source: '')).to eq('direct')
  end
end
