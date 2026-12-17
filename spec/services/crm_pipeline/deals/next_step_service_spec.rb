require 'rails_helper'

RSpec.describe CrmPipeline::Deals::NextStepService do
  let(:now) { Time.zone.parse('2026-12-17 12:00') }
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account, value: 1800) }
  let(:modules) { { crm: true, proposals: true, pix: true, finance: true } }

  def proposal(status, **attrs)
    build_stubbed(:proposal, account: account, deal: deal, status: status, number: 'P-1', total: 1800, **attrs)
  end

  def charge(status, **attrs)
    build_stubbed(:pix_charge, account: account, deal: deal, status: status, amount: 1800, created_at: now - 1.hour, **attrs)
  end

  def task(due_at, **attrs)
    build_stubbed(:crm_task, account: account, deal: deal, due_at: due_at, **attrs)
  end

  def payment(status = 'none', paid: 0, reference: 1800)
    { status: status, paid_amount: paid, reference_amount: reference, remaining_amount: [reference - paid, 0].max }
  end

  def next_step(proposals: [], charges: [], tasks: [], pay: payment, mods: modules)
    described_class.new(deal: deal, proposals: proposals, charges: charges, tasks: tasks, payment: pay, modules: mods, now: now).perform
  end

  it 'asks for a first action on an open deal with nothing going on' do
    expect(next_step[:code]).to eq('no_next_action')
  end

  it 'puts an overdue task above everything but a lost deal' do
    result = next_step(tasks: [task(now - 2.hours)], charges: [charge('pending', expires_at: now + 2.hours)])
    expect(result[:code]).to eq('task_overdue')
    expect(result[:candidates]).to eq(%w[task_overdue pix_expiring pix_pending])
  end

  it 'never pushes a lost deal' do
    deal.update!(status: 'lost', lost_reason: create(:deal_loss_reason, account: account))
    expect(next_step(tasks: [task(now - 1.hour)])[:code]).to eq('deal_lost')
  end

  it 'warns about a Pix that expires within a day' do
    expect(next_step(charges: [charge('pending', expires_at: now + 3.hours)])[:code]).to eq('pix_expiring')
  end

  it 'waits on a pending Pix that is not about to expire' do
    result = next_step(charges: [charge('pending', expires_at: now + 3.days)])
    expect(result[:code]).to eq('pix_pending')
    expect(result[:data]).to include(amount: 1800.0)
  end

  it 'offers a new charge when the last one expired unpaid' do
    expect(next_step(charges: [charge('expired', expires_at: now - 1.day)])[:code]).to eq('pix_expired')
  end

  it 'does not treat a canceled charge as expired' do
    expect(next_step(charges: [charge('canceled')])[:code]).to eq('no_next_action')
  end

  it 'bills an accepted proposal that has no charge yet' do
    result = next_step(proposals: [proposal('accepted', accepted_at: now - 1.day)])
    expect(result[:code]).to eq('proposal_accepted_unbilled')
    expect(result[:data]).to include(total: 1800.0, can_charge: true)
  end

  it 'does not bill an accepted proposal when the Pix module is off, but still points at it' do
    result = next_step(proposals: [proposal('accepted', accepted_at: now - 1.day)], mods: modules.merge(pix: false))
    expect(result[:data]).to include(can_charge: false)
  end

  it 'asks for the balance after a deposit instead of calling the deal paid' do
    result = next_step(proposals: [proposal('accepted', accepted_at: now - 2.days)],
                       charges: [charge('paid', amount: 500, paid_at: now - 1.day)], pay: payment('partial', paid: 500))
    expect(result[:code]).to eq('payment_partial')
    expect(result[:data]).to include(remaining_amount: 1300)
    expect(result[:candidates]).not_to include('payment_settled')
  end

  it 'waits for the second installment while it is out' do
    result = next_step(charges: [charge('paid', amount: 900), charge('pending', amount: 900, expires_at: now + 5.days)],
                       pay: payment('partial', paid: 900))
    expect(result[:code]).to eq('pix_pending')
  end

  it 'flags a proposal past its validity' do
    result = next_step(proposals: [proposal('sent', sent_at: now - 10.days, valid_until: now.to_date - 1)])
    expect(result[:code]).to eq('proposal_expired')
  end

  it 'flags a proposal about to expire' do
    result = next_step(proposals: [proposal('sent', sent_at: now - 1.day, valid_until: now.to_date + 1)])
    expect(result[:code]).to eq('proposal_expiring')
  end

  it 'suggests a follow-up for a proposal unanswered for days' do
    result = next_step(proposals: [proposal('sent', sent_at: now - 4.days, valid_until: now.to_date + 20)])
    expect(result[:code]).to eq('proposal_waiting')
  end

  it 'just waits on a proposal sent today' do
    result = next_step(proposals: [proposal('sent', sent_at: now - 2.hours, valid_until: now.to_date + 20)])
    expect(result[:code]).to eq('proposal_sent')
  end

  it 'prefers a task due today over waiting on a fresh proposal' do
    result = next_step(proposals: [proposal('sent', sent_at: now - 2.hours, valid_until: now.to_date + 20)],
                       tasks: [task(now + 2.hours)])
    expect(result[:code]).to eq('task_due_today')
  end

  context 'with a won deal' do
    before { deal.update!(status: 'won') }

    it 'plans the after-sale when paid in full and nothing is scheduled' do
      result = next_step(charges: [charge('paid', paid_at: now - 1.hour)], pay: payment('settled', paid: 1800))
      expect(result[:code]).to eq('post_sale')
      expect(result[:candidates]).to include('payment_settled')
    end

    it 'says the payment is missing when the deal was won without money recorded' do
      expect(next_step[:code]).to eq('payment_missing')
    end

    it 'shows the next scheduled task when one exists' do
      result = next_step(tasks: [task(now + 3.days)], pay: payment('settled', paid: 1800))
      expect(result[:code]).to eq('task_upcoming')
    end
  end

  it 'is deterministic for the same input' do
    input = { tasks: [task(now + 2.hours), task(now + 1.hour)], charges: [charge('pending', expires_at: now + 2.days)] }
    expect(Array.new(3) { next_step(**input) }.uniq.size).to eq(1)
  end
end
