require 'rails_helper'

describe AccountTimeZoneHelper do
  let(:account) { create(:account) }
  let(:utc_time) { Time.utc(2026, 12, 11, 20, 17) }

  it 'uses the time zone chosen during onboarding' do
    account.update!(custom_attributes: { 'timezone' => 'America/Sao_Paulo' })

    expect(helper.account_time(account, utc_time).strftime('%H:%M')).to eq('17:17')
  end

  it 'falls back to the reporting time zone' do
    account.update!(reporting_timezone: 'America/Manaus')

    expect(helper.account_time(account, utc_time).strftime('%H:%M')).to eq('16:17')
  end

  it 'ignores an unknown time zone and uses UTC' do
    account.update!(custom_attributes: { 'timezone' => 'Nowhere/Invalid' })

    expect(helper.account_time(account, utc_time).strftime('%H:%M')).to eq('20:17')
  end

  it 'uses UTC when the account has no time zone' do
    expect(helper.account_time_zone(account).name).to eq('UTC')
  end
end
