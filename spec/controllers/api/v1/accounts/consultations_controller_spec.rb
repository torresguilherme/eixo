require 'rails_helper'

RSpec.describe 'Consultations API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:headers) { agent.create_new_auth_token }

  before { account.enable_features!('consultations') }

  describe 'GET /api/v1/accounts/{account.id}/consultations' do
    let!(:consultation) { create(:consultation, account: account, contact: contact, notes: 'Avaliação') }

    it 'returns the consultations of the account' do
      get "/api/v1/accounts/#{account.id}/consultations", headers: headers

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([consultation.id])
    end

    it 'filters by status' do
      create(:consultation, account: account, contact: contact, status: 'completed')

      get "/api/v1/accounts/#{account.id}/consultations", params: { status: 'completed' }, headers: headers

      expect(response.parsed_body['payload'].length).to eq(1)
    end

    it 'returns unprocessable entity for a malformed start date' do
      get "/api/v1/accounts/#{account.id}/consultations", params: { start_date: 'not-a-date' }, headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.date_range.invalid'))
    end

    it 'returns unprocessable entity for an unknown status' do
      get "/api/v1/accounts/#{account.id}/consultations",
          params: { status: 'nope' }, headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end

    it 'does not return consultations from another account' do
      other = create(:consultation)

      get "/api/v1/accounts/#{account.id}/consultations", headers: headers

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other.id)
    end

    context 'when the consultations feature is disabled' do
      it 'returns unauthorized' do
        account.disable_features!('consultations')

        get "/api/v1/accounts/#{account.id}/consultations", headers: headers

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/consultations"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/consultations' do
    it 'creates the consultation' do
      expect do
        post "/api/v1/accounts/#{account.id}/consultations",
             params: { consultation: { contact_id: contact.id, scheduled_at: 1.day.from_now.iso8601 } },
             headers: headers, as: :json
      end.to change(Consultation, :count).by(1)

      expect(response).to have_http_status(:success)
    end

    it 'returns unprocessable entity without a contact' do
      post "/api/v1/accounts/#{account.id}/consultations",
           params: { consultation: { scheduled_at: 1.day.from_now.iso8601 } }, headers: headers, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'refuses to double-book a professional and explains why' do
      slot = 1.day.from_now.change(hour: 9)
      create(:consultation, account: account, contact: contact, professional: administrator, scheduled_at: slot)

      expect do
        post "/api/v1/accounts/#{account.id}/consultations",
             params: { consultation: { contact_id: contact.id, professional_id: administrator.id, scheduled_at: slot.iso8601 } },
             headers: headers, as: :json
      end.not_to change(Consultation, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['message']).to include(I18n.t('errors.consultations.professional_busy'))
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/consultations/{id}' do
    let(:consultation) { create(:consultation, account: account, contact: contact) }

    it 'updates the consultation' do
      put "/api/v1/accounts/#{account.id}/consultations/#{consultation.id}",
          params: { consultation: { status: 'completed', notes: 'Retorno feito' } }, headers: headers, as: :json

      expect(response).to have_http_status(:success)
      expect(consultation.reload.status).to eq('completed')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/consultations/{id}' do
    let!(:consultation) { create(:consultation, account: account, contact: contact) }

    it 'deletes the consultation' do
      expect do
        delete "/api/v1/accounts/#{account.id}/consultations/#{consultation.id}",
               headers: administrator.create_new_auth_token
      end.to change(Consultation, :count).by(-1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/consultations/#{consultation.id}", headers: headers

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
