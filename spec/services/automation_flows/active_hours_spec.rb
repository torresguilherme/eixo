require 'rails_helper'

RSpec.describe AutomationFlows::ActiveHours do
  let(:timezone) { 'UTC' }

  def hours(config)
    described_class.new(config, timezone)
  end

  it 'is always active when disabled' do
    expect(hours({ 'enabled' => false }).covers?(Time.find_zone!('UTC').parse('2030-01-07 03:00'))).to be(true)
  end

  it 'is always active when there is no config at all' do
    expect(hours(nil).covers?).to be(true)
  end

  it 'covers a time inside the window on a listed day' do
    config = { 'enabled' => true, 'days' => [1], 'start' => '09:00', 'end' => '18:00' }
    expect(hours(config).covers?(Time.find_zone!('UTC').parse('2030-01-07 12:30'))).to be(true)
  end

  it 'does not cover a time outside the window' do
    config = { 'enabled' => true, 'days' => [1], 'start' => '09:00', 'end' => '18:00' }
    expect(hours(config).covers?(Time.find_zone!('UTC').parse('2030-01-07 08:59'))).to be(false)
    expect(hours(config).covers?(Time.find_zone!('UTC').parse('2030-01-07 18:01'))).to be(false)
  end

  it 'does not cover a day not listed' do
    config = { 'enabled' => true, 'days' => [1], 'start' => '09:00', 'end' => '18:00' }
    expect(hours(config).covers?(Time.find_zone!('UTC').parse('2030-01-08 12:00'))).to be(false)
  end

  it 'covers every day when no days are listed but the window is enabled' do
    config = { 'enabled' => true, 'start' => '09:00', 'end' => '18:00' }
    expect(hours(config).covers?(Time.find_zone!('UTC').parse('2030-01-08 12:00'))).to be(true)
  end

  it 'evaluates the window in the given time zone' do
    config = { 'enabled' => true, 'days' => [1], 'start' => '09:00', 'end' => '18:00' }
    # 12:00 in Sao Paulo is 15:00 UTC; inside the window either way, but the local 03:00
    # (06:00 UTC) is outside only when read in the account zone.
    sao_paulo = described_class.new(config, 'America/Sao_Paulo')
    expect(sao_paulo.covers?(Time.find_zone!('America/Sao_Paulo').parse('2030-01-07 03:00'))).to be(false)
    expect(sao_paulo.covers?(Time.find_zone!('America/Sao_Paulo').parse('2030-01-07 12:00'))).to be(true)
  end
end
