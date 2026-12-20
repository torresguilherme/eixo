require 'rails_helper'

RSpec.describe CrmPipeline::Deals::PaymentSummary do
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account, value: 1800) }

  def summary(proposals: [], charges: [], transactions: [])
    described_class.new(deal: deal, proposals: account.proposals.where(id: proposals.map(&:id)),
                        charges: account.pix_charges.where(id: charges.map(&:id)),
                        transactions: account.finance_transactions.where(id: transactions.map(&:id))).perform
  end

  def charge(status, amount)
    create(:pix_charge, account: account, deal: deal, status: status, amount: amount)
  end

  def entry(status, amount, pix_charge_id: nil, kind: 'income')
    create(:finance_transaction, account: account, finance_account: create(:finance_account, account: account),
                                 deal: deal, status: status, amount: amount, kind: kind, pix_charge_id: pix_charge_id)
  end

  it 'reports nothing received yet' do
    expect(summary).to include(status: 'none', paid_amount: 0.0, remaining_amount: 1800.0, reference_source: 'deal')
  end

  it 'treats a deposit as partial, never as settled' do
    expect(summary(charges: [charge('paid', 500)])).to include(status: 'partial', paid_amount: 500.0, remaining_amount: 1300.0)
  end

  it 'settles when the installments add up' do
    result = summary(charges: [charge('paid', 900), charge('paid', 900)])
    expect(result).to include(status: 'settled', remaining_amount: 0.0)
  end

  it 'ignores pending, expired and canceled charges as money received' do
    result = summary(charges: [charge('pending', 600), charge('expired', 600), charge('canceled', 600)])
    expect(result).to include(status: 'none', paid_amount: 0.0, pending_amount: 600.0)
  end

  it 'does not count a paid charge twice through its finance entry' do
    paid = charge('paid', 1800)
    result = summary(charges: [paid], transactions: [entry('paid', 1800, pix_charge_id: paid.id)])
    expect(result).to include(status: 'settled', paid_amount: 1800.0)
  end

  it 'counts income booked by hand and keeps planned receivables apart' do
    result = summary(transactions: [entry('paid', 300), entry('planned', 1500), entry('paid', 999, kind: 'expense')])
    expect(result).to include(status: 'partial', paid_amount: 300.0, planned_amount: 1500.0)
  end

  it 'counts a receipt in a legacy account without a currency as BRL' do
    receipt = entry('paid', 300)
    receipt.finance_account.update!(currency: nil)

    expect(summary(transactions: [receipt])).to include(paid_amount: 300.0, remaining_amount: 1500.0)
  end

  it 'compares with the accepted proposal total when there is one' do
    proposal = create(:proposal, account: account, deal: deal, status: 'accepted',
                                 proposal_items_attributes: [{ name: 'Projeto', quantity: 1, unit_price: 2000 }])
    result = summary(proposals: [proposal], charges: [charge('paid', 1800)])
    expect(result).to include(status: 'partial', reference_amount: 2000.0, reference_source: 'proposal')
  end

  it 'keeps BRL Pix and unrelated account currencies out of a USD balance' do
    deal.update!(currency: 'USD')
    expect(summary(charges: [charge('paid', 500)], transactions: [entry('paid', 300)])).to include(
      currency: 'USD', status: 'none', paid_amount: 0.0, remaining_amount: 1800.0
    )
  end

  it 'reports money received on a deal without an amount' do
    deal.update!(value: 0)
    expect(summary(charges: [charge('paid', 100)])).to include(status: 'received')
  end
end
