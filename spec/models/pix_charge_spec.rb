require 'rails_helper'

RSpec.describe PixCharge, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:contact).optional }
    it { is_expected.to belong_to(:deal).optional }
    it { is_expected.to belong_to(:proposal).optional }
  end

  describe 'defaults' do
    it 'generates a public token and builds the public path' do
      charge = create(:pix_charge)

      expect(charge.public_token).to be_present
      expect(charge.public_path).to eq("/pix/#{charge.public_token}")
    end

    it 'generates a webhook token and builds the webhook path' do
      charge = create(:pix_charge)

      expect(charge.webhook_token).to be_present
      expect(charge.webhook_path).to eq("/webhooks/pix/#{charge.webhook_token}")
    end
  end

  describe '#confirm_payment!' do
    it 'marks a pending charge as paid and stamps paid_at' do
      charge = create(:pix_charge)

      charge.confirm_payment!

      expect(charge).to be_paid
      expect(charge.paid_at).to be_present
    end

    it 'keeps the original paid_at on a repeated confirmation' do
      charge = create(:pix_charge, status: 'paid', paid_at: 1.hour.ago)

      charge.confirm_payment!

      expect(charge.paid_at).to be_within(1.second).of(1.hour.ago)
    end

    it 'does not confirm a canceled charge' do
      charge = create(:pix_charge, status: 'canceled')

      charge.confirm_payment!

      expect(charge.reload).to be_canceled
      expect(charge.paid_at).to be_nil
    end

    it 'does not confirm an expired charge' do
      charge = create(:pix_charge, status: 'expired')

      charge.confirm_payment!

      expect(charge.reload).to be_expired
      expect(charge.paid_at).to be_nil
    end

    it 'does not book income for a confirmation of a terminal charge' do
      account = create(:account)
      create(:finance_account, account: account)
      charge = create(:pix_charge, account: account, status: 'canceled')

      expect { charge.confirm_payment! }
        .not_to(change { account.finance_transactions.count })
    end
  end

  describe 'automatic finance income' do
    let(:account) { create(:account) }

    before { create(:finance_account, account: account) }

    it 'records an income transaction when the charge becomes paid' do
      charge = create(:pix_charge, account: account, amount: 250)

      expect { charge.update!(status: 'paid') }
        .to change { account.finance_transactions.count }.by(1)

      transaction = charge.reload.finance_transaction
      expect(transaction).to be_income
      expect(transaction).to be_paid
      expect(transaction.amount).to eq(250)
    end

    it 'records an income transaction for a charge created already paid' do
      expect { create(:pix_charge, account: account, status: 'paid') }
        .to change { account.finance_transactions.count }.by(1)
    end

    it 'does not record a second entry when the paid charge is edited' do
      charge = create(:pix_charge, account: account, status: 'paid')

      expect { charge.update!(description: 'Nova descrição') }
        .not_to(change { account.finance_transactions.count })
    end

    it 'preserves the status and amount of a recorded receipt' do
      charge = create(:pix_charge, account: account, status: 'paid')

      expect(charge.update(status: 'pending')).to be(false)
      expect(charge.update(status: 'paid', amount: charge.amount + 1)).to be(false)
      expect(charge.reload).to be_paid
      expect(charge.finance_transaction.amount).to eq(charge.amount)
    end
  end

  describe '#br_code' do
    let(:charge) { create(:pix_charge, pix_key: 'financeiro@eixo.com', amount: 123.45, description: 'Pedido 42') }

    it 'builds the EMV payload with the receiver and amount' do
      code = charge.br_code

      expect(code).to start_with('000201')
      expect(code).to include('br.gov.bcb.pix')
      expect(code).to include('financeiro@eixo.com')
      expect(code).to include('5303986')
      expect(code).to include('5406123.45')
      expect(code).to include('5802BR')
      expect(code).to match(/6304[A-F0-9]{4}\z/)
    end

    it 'does not mark a charge without a real txid as single-use' do
      code = charge.br_code

      expect(code).to include('0503***')
      expect(code).not_to start_with('0002010102')
    end

    it 'embeds a custom txid and marks the code single-use' do
      charge.update!(txid: 'PEDIDO42')
      code = charge.br_code

      expect(code).to include('0508PEDIDO42')
      expect(code).to start_with('000201010212')
    end
  end

  describe '#overdue?' do
    it 'is true when the expiry passed on a pending charge' do
      charge = create(:pix_charge, expires_at: 1.hour.ago)

      expect(charge.overdue?).to be(true)
    end

    it 'is false once the charge is paid' do
      charge = create(:pix_charge, status: 'paid', expires_at: 1.hour.ago)

      expect(charge.overdue?).to be(false)
    end
  end

  describe 'status timestamps' do
    it 'stamps paid_at when the charge is paid' do
      charge = create(:pix_charge)
      charge.update!(status: 'paid')

      expect(charge.paid_at).to be_present
    end

    it 'clears paid_at when the charge leaves the paid status' do
      charge = create(:pix_charge, status: 'paid')

      charge.update!(status: 'pending')

      expect(charge.paid_at).to be_nil
    end
  end

  describe 'account-level receiver inheritance' do
    it 'fills blank receiver fields from the account' do
      account = create(:account, pix_key: 'conta@eixo.com', pix_receiver_name: 'EIXO LTDA', pix_receiver_city: 'SAO PAULO')

      charge = create(:pix_charge, account: account, pix_key: nil, receiver_name: nil, receiver_city: nil)

      expect(charge.pix_key).to eq('conta@eixo.com')
      expect(charge.receiver_name).to eq('EIXO LTDA')
      expect(charge.receiver_city).to eq('SAO PAULO')
    end

    it 'keeps a receiver explicitly set on the charge' do
      account = create(:account, pix_key: 'conta@eixo.com', pix_receiver_name: 'EIXO LTDA', pix_receiver_city: 'SAO PAULO')

      charge = create(:pix_charge, account: account, pix_key: 'outra@eixo.com')

      expect(charge.pix_key).to eq('outra@eixo.com')
    end

    it 'is invalid when neither the charge nor the account has a receiver' do
      charge = build(:pix_charge, account: create(:account), pix_key: nil, receiver_name: nil, receiver_city: nil)

      expect(charge).not_to be_valid
      expect(charge.errors[:pix_key]).to be_present
    end
  end

  describe 'validations' do
    it 'rejects a contact from another account' do
      charge = build(:pix_charge, account: create(:account), contact: create(:contact))

      expect(charge).not_to be_valid
      expect(charge.errors[:base]).to be_present
    end

    it 'rejects a receiver name beyond the BR Code limit' do
      charge = build(:pix_charge, receiver_name: 'A' * 26)

      expect(charge).not_to be_valid
    end

    it 'rejects an invalid txid' do
      charge = build(:pix_charge, txid: 'pedido 42')

      expect(charge).not_to be_valid
    end

    it 'rejects a blank or zero amount' do
      expect(build(:pix_charge, amount: 0)).not_to be_valid
      expect(build(:pix_charge, amount: nil)).not_to be_valid
    end

    it 'stores a blank txid as nil so repeated blank charges do not collide' do
      account = create(:account)

      first = create(:pix_charge, account: account, txid: '')
      second = create(:pix_charge, account: account, txid: nil)

      expect(first.reload.txid).to be_nil
      expect(second).to be_persisted
    end

    it 'names the offending attributes in pt_BR' do
      charge = build(:pix_charge, pix_key: nil)

      I18n.with_locale(:pt_BR) do
        charge.valid?

        expect(charge.errors.full_messages).to include(
          'Chave Pix não pode ficar em branco'
        )
      end
    end
  end
end
