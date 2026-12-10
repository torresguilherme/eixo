require 'rails_helper'

RSpec.describe Pix::ExpireOverdueChargesJob, type: :job do
  it 'expires pending charges whose validity passed' do
    charge = create(:pix_charge, status: 'pending', expires_at: 1.hour.ago)

    described_class.perform_now

    expect(charge.reload).to be_expired
  end

  it 'keeps charges that are still within their validity' do
    charge = create(:pix_charge, status: 'pending', expires_at: 1.hour.from_now)

    described_class.perform_now

    expect(charge.reload).to be_pending
  end

  it 'ignores pending charges without an expiry' do
    charge = create(:pix_charge, status: 'pending', expires_at: nil)

    described_class.perform_now

    expect(charge.reload).to be_pending
  end

  it 'does not touch an already paid charge' do
    charge = create(:pix_charge, status: 'paid', expires_at: 1.hour.ago)

    described_class.perform_now

    expect(charge.reload).to be_paid
  end
end
