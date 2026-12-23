require 'rails_helper'

RSpec.describe FinanceTransactionLifecycle do
  include ActiveJob::TestHelper

  let(:account) { create(:account) }
  let(:finance_account) { create(:finance_account, account: account, currency: 'BRL') }
  let(:user) { create(:user, account: account) }

  def entry(**attributes)
    create(:finance_transaction, account: account, finance_account: finance_account, **attributes)
  end

  def history_of(record)
    FinanceTransactionChange.where(finance_transaction_id: record.id).chronological
  end

  describe 'an entry confirmed by hand' do
    let(:paid) { entry(status: 'paid', amount: '100.00') }

    it 'cannot be deleted, not even after going back to planned' do
      expect(paid.destroy).to be(false)

      paid.update!(status: 'planned', change_reason: 'Marcado por engano')

      expect(paid.reload).not_to be_deletable
      expect(paid.destroy).to be(false)
      expect(FinanceTransaction.exists?(paid.id)).to be(true)
    end

    it 'remembers the confirmation of an entry paid before the column existed' do
      paid.update_columns(confirmed_at: nil) # rubocop:disable Rails/SkipsModelValidations

      paid.reload.update!(status: 'planned', change_reason: 'Correção')

      expect(paid.reload.confirmed_at).to be_present
      expect(paid).not_to be_deletable
    end

    it 'needs a reason to go back to planned, be cancelled or change the money' do
      expect(paid.update(status: 'planned')).to be(false)
      expect(paid.reload.update(status: 'canceled')).to be(false)
      expect(paid.reload.update(amount: '90.00')).to be(false)
      expect(paid.errors[:change_reason]).to be_present
      expect(paid.reload.amount).to eq(100)
    end

    it 'keeps the reason next to the values before and after' do
      paid.update!(amount: '90.00', change_reason: 'Taxa descontada')

      expect(history_of(paid).last).to have_attributes(reason: 'Taxa descontada', changed_fields: { 'amount' => %w[100.00 90.00] })
      expect(paid.change_reason).to be_nil
    end

    it 'takes notes, category and a first link without a reason' do
      expect(paid.update(notes: 'Recibo 12', contact: create(:contact, account: account))).to be(true)
      expect(paid.update(contact: create(:contact, account: account))).to be(false)
    end

    it 'refuses a payment date in the future' do
      expect(paid.update(paid_on: 3.days.from_now.to_date.iso8601, change_reason: 'x')).to be(false)
      expect(paid.errors[:paid_on]).to be_present
    end
  end

  describe 'a planned entry' do
    it 'can be deleted while nothing was confirmed' do
      expect(entry(status: 'planned').destroy).to be_truthy
    end

    it 'can be cancelled without a reason, stays frozen and can come back' do
      planned = entry(status: 'planned')
      planned.update!(status: 'canceled')

      expect(planned.update(amount: '5.00')).to be(false)
      expect(planned.reload.update(status: 'paid')).to be(false)
      expect(planned.reload.update(status: 'planned')).to be(true)
    end
  end

  describe 'a Pix receipt' do
    let(:charge) { create(:pix_charge, account: account, amount: 80) }
    let(:receipt) do
      finance_account
      charge.confirm_payment!(end_to_end_id: 'E123')
      charge.reload.finance_transaction
    end

    it 'never changes its payment by hand, even with a reason' do
      %w[planned canceled].each do |status|
        expect(receipt.reload.update(status: status, change_reason: 'Quero apagar')).to be(false)
      end
      expect(receipt.reload.update(amount: '1.00', change_reason: 'x')).to be(false)
      expect(receipt.destroy).to be(false)
    end

    it 'keeps the paid charge, so the receipt never becomes an ordinary entry' do
      receipt

      expect(charge.reload.destroy).to be(false)
      expect(receipt.reload.pix_charge_id).to eq(charge.id)
    end

    it 'tells a provider confirmation from one made by hand' do
      by_hand = create(:pix_charge, account: account)
      by_hand.update!(status: :paid)

      expect(receipt.pix_charge).to have_attributes(confirmation_source: 'provider', end_to_end_id: 'E123')
      expect(by_hand.reload.confirmation_source).to eq('manual')
    end

    it 'locks a provider confirmation even before it is reconciled' do
      charge.confirm_payment!
      expect(charge.reload.finance_transaction).to be_nil

      expect(charge.update(status: :pending)).to be(false)
      expect(charge.reload.update(amount: 1)).to be(false)
    end
  end

  describe 'refunds' do
    let(:sale) { entry(status: 'paid', amount: '100.00') }

    def refund(target, amount, reason: 'Cliente devolveu')
      Finance::RefundTransaction.new(transaction: target, user: user, attributes: { amount: amount, reason: reason }).perform
    end

    it 'adds an opposite entry linked to the original, which stays paid' do
      back = refund(sale, '40.00')

      expect(back).to have_attributes(kind: 'expense', status: 'paid', amount: 40, reversal_of_id: sale.id)
      expect(sale.reload).to have_attributes(status: 'paid', refunded_amount: 40)
      expect(history_of(back).last.reason).to eq('Cliente devolveu')
      expect(Finance::Summary.new(account).as_json[:balance][:realized]).to eq(60.0)
    end

    it 'never returns more than was received, across several refunds' do
      refund(sale, '70.00')

      expect { refund(sale, '30.01') }.to raise_error(ActiveRecord::RecordInvalid)
      expect(refund(sale, '30.00')).to be_persisted
      expect { refund(sale, '0.01') }.to raise_error(ActiveRecord::RecordInvalid)
    end

    it 'needs a reason and a confirmed entry' do
      expect { refund(sale, '10.00', reason: '') }.to raise_error(ActiveRecord::RecordInvalid)
      expect { refund(entry(status: 'planned'), '1.00') }.to raise_error(ActiveRecord::RecordInvalid)
      expect { refund(refund(sale, '10.00'), '1.00') }.to raise_error(ActiveRecord::RecordInvalid)
    end

    it 'locks the original payment until the refund is cancelled' do
      back = refund(sale, '40.00')
      expect(sale.reload.update(status: 'canceled', change_reason: 'x')).to be(false)

      back.update!(status: 'canceled', change_reason: 'Lançado errado')

      expect(sale.reload.update(status: 'canceled', change_reason: 'Venda desfeita')).to be(true)
    end

    it 'comes off what the deal received, for manual and Pix receipts' do
      deal = create(:deal, account: account, value: 180)
      charge = create(:pix_charge, account: account, amount: 80, deal: deal)
      finance_account
      charge.confirm_payment!
      manual = entry(status: 'paid', amount: '100.00', deal: deal)

      refund(manual, '100.00')
      refund(charge.reload.finance_transaction, '30.00')

      summary = CrmPipeline::Deals::PaymentSummary.new(deal: deal, proposals: deal.proposals, charges: deal.commercial_pix_charges,
                                                       transactions: deal.finance_transactions)
      expect(summary.perform).to include(paid_amount: 50.0, remaining_amount: 130.0, status: 'partial')
      expect(summary.available_for_pix).to eq(130)
    end
  end

  describe 'two people on the same entry' do
    it 'refuses the change made over an outdated copy' do
      first = entry(status: 'planned')
      second = FinanceTransaction.find(first.id)
      first.update!(status: 'paid')

      expect { second.update!(amount: '1.00') }.to raise_error(ActiveRecord::StaleObjectError)
      expect(history_of(first).count).to eq(2)
    end

    it 'refuses to cancel an entry refunded in the meantime' do
      sale = entry(status: 'paid', amount: '100.00')
      outdated = FinanceTransaction.find(sale.id)
      Finance::RefundTransaction.new(transaction: sale, user: user, attributes: { amount: '100.00', reason: 'x' }).perform

      # Refunds of the outdated copy were read before this one existed.
      allow(outdated).to receive(:refunded_amount).and_return(0)
      expect { outdated.update!(status: 'canceled', change_reason: 'y') }.to raise_error(ActiveRecord::StaleObjectError)
    end
  end

  describe 'records linked to an entry' do
    it 'keeps a receipt and says which deal was deleted' do
      deal = create(:deal, account: account, name: 'Reforma')
      receipt = entry(status: 'paid', deal: deal)

      deal.destroy!

      expect(receipt.reload.deal_id).to be_nil
      expect(history_of(receipt).last).to have_attributes(changed_fields: { 'deal_id' => [deal.id, nil] }, reason: include('Reforma'))
    end

    it 'moves receipts and deals of a merged contact, instead of losing them' do
      kept = create(:contact, account: account)
      merged = create(:contact, account: account, name: 'Marina')
      deal = create(:deal, account: account, contact: merged)
      receipt = entry(status: 'paid', deal: deal, contact: merged)

      perform_enqueued_jobs { ContactMergeAction.new(account: account, base_contact: kept, mergee_contact: merged).perform }

      expect(deal.reload.contact_id).to eq(kept.id)
      expect(receipt.reload).to have_attributes(contact_id: kept.id, deal_id: deal.id)
      expect(history_of(receipt).last.reason).to include('Marina')
    end

    it 'goes away with the account, paid entries included' do
      paid = entry(status: 'paid')

      perform_enqueued_jobs { account.destroy! }

      expect(FinanceTransaction.exists?(paid.id)).to be(false)
      expect(history_of(paid)).to be_empty
    end

    it 'does not let an account with entries change currency' do
      entry

      expect(finance_account.update(currency: 'USD')).to be(false)
    end
  end

  describe 'the day of a payment' do
    before { account.update!(reporting_timezone: 'America/Sao_Paulo') }

    it 'belongs to the month in the company time zone' do
      # 22:30 on 31 December in São Paulo is already January in UTC.
      paid = travel_to(Time.utc(2027, 1, 1, 1, 30)) { entry(status: 'paid', amount: '10.00', due_date: '2026-11-05') }

      totals = lambda do |from, upto|
        Finance::Summary.new(account, start_date: Date.parse(from), end_date: Date.parse(upto)).as_json[:income][:paid]
      end
      expect(paid.paid_on).to eq(Date.new(2026, 12, 31))
      expect(totals.call('2026-12-01', '2026-12-31')).to eq(10.0)
      expect(totals.call('2027-01-01', '2027-01-31')).to eq(0.0)
      expect(totals.call('2026-11-01', '2026-11-30')).to eq(0.0)
    end

    it 'keeps the day typed by the person' do
      paid = entry(status: 'paid', paid_on: '2026-12-10')

      expect(paid.reload.paid_on).to eq(Date.new(2026, 12, 10))
    end
  end
end
