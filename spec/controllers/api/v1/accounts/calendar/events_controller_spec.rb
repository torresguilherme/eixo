require 'rails_helper'

RSpec.describe 'Calendar events API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:headers) { agent.create_new_auth_token }

  before { account.enable_features!('calendar') }

  describe 'GET /api/v1/accounts/{account.id}/calendar/events' do
    let!(:event) { create(:calendar_event, account: account, title: 'Reunião A') }

    it 'returns the events of the account' do
      get "/api/v1/accounts/#{account.id}/calendar/events", headers: headers

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([event.id])
    end

    it 'filters by status' do
      create(:calendar_event, account: account, status: 'done')

      get "/api/v1/accounts/#{account.id}/calendar/events", params: { status: 'done' }, headers: headers

      expect(response.parsed_body['payload'].length).to eq(1)
    end

    it 'returns unprocessable entity for a malformed start date' do
      get "/api/v1/accounts/#{account.id}/calendar/events", params: { start_date: 'not-a-date' }, headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.date_range.invalid'))
    end

    it 'returns unprocessable entity for an unknown status' do
      get "/api/v1/accounts/#{account.id}/calendar/events",
          params: { status: 'nope' }, headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end

    it 'does not return events from another account' do
      other = create(:calendar_event)

      get "/api/v1/accounts/#{account.id}/calendar/events", headers: headers

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other.id)
    end

    context 'when the calendar feature is disabled' do
      it 'returns unauthorized' do
        account.disable_features!('calendar')

        get "/api/v1/accounts/#{account.id}/calendar/events", headers: headers

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/calendar/events"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/calendar/events' do
    it 'creates the event' do
      expect do
        post "/api/v1/accounts/#{account.id}/calendar/events",
             params: { calendar_event: { title: 'Retorno', starts_at: 1.day.from_now.iso8601,
                                         ends_at: (1.day.from_now + 1.hour).iso8601 } },
             headers: headers, as: :json
      end.to change(CalendarEvent, :count).by(1)

      expect(response).to have_http_status(:success)
    end

    it 'returns unprocessable entity without a title' do
      post "/api/v1/accounts/#{account.id}/calendar/events",
           params: { calendar_event: { starts_at: 1.day.from_now.iso8601 } }, headers: headers, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'stores the email reminder lead time' do
      post "/api/v1/accounts/#{account.id}/calendar/events",
           params: { calendar_event: { title: 'Retorno', starts_at: 1.day.from_now.iso8601,
                                       reminder_minutes_before: 60 } },
           headers: headers, as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['reminder_minutes_before']).to eq(60)
    end

    it 'returns unprocessable entity for an unsupported reminder lead time' do
      post "/api/v1/accounts/#{account.id}/calendar/events",
           params: { calendar_event: { title: 'Retorno', starts_at: 1.day.from_now.iso8601,
                                       reminder_minutes_before: 7 } },
           headers: headers, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/calendar/events/{id}' do
    let(:event) { create(:calendar_event, account: account) }

    it 'updates the event' do
      put "/api/v1/accounts/#{account.id}/calendar/events/#{event.id}",
          params: { calendar_event: { status: 'done' } }, headers: headers, as: :json

      expect(response).to have_http_status(:success)
      expect(event.reload.status).to eq('done')
    end

    it 'updates the email reminder lead time' do
      put "/api/v1/accounts/#{account.id}/calendar/events/#{event.id}",
          params: { calendar_event: { reminder_minutes_before: 30 } }, headers: headers, as: :json

      expect(response).to have_http_status(:success)
      expect(event.reload.reminder_minutes_before).to eq(30)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/calendar/events/{id}/sync' do
    let(:event) { create(:calendar_event, account: account) }

    it 'pushes the event to Google Calendar' do
      service = instance_double(GoogleCalendar::EventSync, upsert: true)
      allow(GoogleCalendar::EventSync).to receive(:new).and_return(service)

      post "/api/v1/accounts/#{account.id}/calendar/events/#{event.id}/sync", headers: headers

      expect(response).to have_http_status(:success)
      expect(service).to have_received(:upsert)
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/calendar/events/{id}' do
    let!(:event) { create(:calendar_event, account: account) }

    it 'deletes the event and removes it from Google Calendar' do
      service = instance_double(GoogleCalendar::EventSync, delete: true)
      allow(GoogleCalendar::EventSync).to receive(:new).and_return(service)

      expect do
        delete "/api/v1/accounts/#{account.id}/calendar/events/#{event.id}",
               headers: administrator.create_new_auth_token
      end.to change(CalendarEvent, :count).by(-1)

      expect(response).to have_http_status(:success)
      expect(service).to have_received(:delete)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/calendar/events/#{event.id}", headers: headers

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
