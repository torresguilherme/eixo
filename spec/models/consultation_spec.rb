require 'rails_helper'

RSpec.describe Consultation, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:contact) }
    it { is_expected.to belong_to(:professional).optional }
    it { is_expected.to belong_to(:created_by).optional }
  end

  describe 'validations' do
    it 'requires a contact and a scheduled time' do
      consultation = build(:consultation, contact: nil, scheduled_at: nil)

      expect(consultation).not_to be_valid
      expect(consultation.errors[:contact]).to be_present
      expect(consultation.errors[:scheduled_at]).to be_present
    end

    it 'rejects a professional that does not belong to the account' do
      account = create(:account)
      consultation = build(:consultation, account: account, professional: create(:user))

      expect(consultation).not_to be_valid
      expect(consultation.errors[:professional]).to be_present
    end

    it 'rejects a contact that does not belong to the account' do
      account = create(:account)
      consultation = build(:consultation, account: account, contact: create(:contact))

      expect(consultation).not_to be_valid
      expect(consultation.errors[:contact]).to be_present
    end

    it 'accepts a professional that belongs to the account' do
      account = create(:account)
      professional = create(:user, account: account)
      consultation = build(:consultation, account: account, professional: professional)

      expect(consultation).to be_valid
    end

    context 'when the professional already has a consultation at that time' do
      let(:account) { create(:account) }
      let(:professional) { create(:user, account: account) }
      let(:slot) { Time.zone.parse('2026-12-11 09:00') }
      let!(:booked) { create(:consultation, account: account, professional: professional, scheduled_at: slot) }

      it 'rejects a second scheduled consultation in the same minute' do
        consultation = build(:consultation, account: account, professional: professional, scheduled_at: slot + 30.seconds)

        expect(consultation).not_to be_valid
        expect(consultation.errors[:base]).to include(I18n.t('errors.consultations.professional_busy'))
      end

      it 'accepts another time, another professional or no professional' do
        other = create(:user, account: account)

        expect(build(:consultation, account: account, professional: professional, scheduled_at: slot + 1.hour)).to be_valid
        expect(build(:consultation, account: account, professional: other, scheduled_at: slot)).to be_valid
        expect(build(:consultation, account: account, professional: nil, scheduled_at: slot)).to be_valid
      end

      it 'frees the slot once the booked consultation is canceled' do
        booked.update!(status: :canceled)

        expect(build(:consultation, account: account, professional: professional, scheduled_at: slot)).to be_valid
      end

      it 'lets the booked consultation itself be updated' do
        booked.notes = 'Paciente confirmou'

        expect(booked).to be_valid
      end
    end
  end

  describe 'scopes' do
    it 'orders by the most recent schedule and filters the period' do
      account = create(:account)
      contact = create(:contact, account: account)
      earlier = create(:consultation, account: account, contact: contact, scheduled_at: 1.day.from_now)
      later = create(:consultation, account: account, contact: contact, scheduled_at: 5.days.from_now)

      expect(account.consultations.ordered).to eq([later, earlier])
      expect(account.consultations.scheduled_from(2.days.from_now)).to contain_exactly(later)
    end
  end
end
