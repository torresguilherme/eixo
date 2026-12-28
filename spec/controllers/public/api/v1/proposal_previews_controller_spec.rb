require 'rails_helper'

RSpec.describe 'Public proposal preview', type: :request do
  let(:proposal) { create(:proposal, title: 'Orçamento público') }

  describe 'GET /p/:token' do
    it 'renders the proposal document' do
      create(:proposal_item, proposal: proposal, name: 'Instalação')

      get "/p/#{proposal.public_token}"

      expect(response).to have_http_status(:success)
      expect(response.body).to include('Orçamento público')
      expect(response.body).to include(proposal.number)
      expect(response.body).to include('Instalação')
    end

    it 'renders the localized status label' do
      get "/p/#{proposal.public_token}"

      expect(response.body).to include(I18n.t('proposals.preview.status.draft', locale: proposal.account.locale))
      expect(proposal.reload).to be_draft
    end

    it 'formats quantities with the account locale instead of 1.0' do
      proposal.account.update!(locale: 'pt_BR')
      create(:proposal_item, proposal: proposal, name: 'Instalação', quantity: 1)
      create(:proposal_item, proposal: proposal, name: 'Rodapé', quantity: 2.5)

      get "/p/#{proposal.public_token}"

      expect(response.body).to include('<td class="num">1</td>')
      expect(response.body).to include('<td class="num">2,5</td>')
      expect(response.body).not_to include('<td class="num">1.0</td>')
    end

    it 'wraps the items table so it scrolls on small screens' do
      get "/p/#{proposal.public_token}"

      expect(response.body).to include('class="table-wrap"')
    end

    it 'returns not found for an unknown token' do
      get '/p/does-not-exist'

      expect(response).to have_http_status(:not_found)
    end

    it 'renders a branded not-found page for an unknown token' do
      get '/p/does-not-exist', params: { locale: 'en' }

      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(I18n.t('public.not_found.title', locale: :en))
      expect(response.body).to include(I18n.t('proposals.not_found', locale: :en))
    end
  end

  describe 'GET /p/:token/pdf' do
    it 'returns the proposal as a PDF document' do
      create(:proposal_item, proposal: proposal, name: 'Instalação')

      get "/p/#{proposal.public_token}/pdf"

      expect(response).to have_http_status(:success)
      expect(response.media_type).to eq('application/pdf')
      expect(response.body).to start_with('%PDF')
    end

    it 'returns not found for an unknown token' do
      get '/p/does-not-exist/pdf'

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /p/:token/accept' do
    it 'records the client acceptance and redirects back to the proposal' do
      post "/p/#{proposal.public_token}/accept"

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to("/p/#{proposal.public_token}")
      expect(proposal.reload).to be_accepted
    end

    it 'returns not found for an unknown token' do
      post '/p/does-not-exist/accept'

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /p/:token/reject' do
    it 'records the client rejection' do
      post "/p/#{proposal.public_token}/reject"

      expect(response).to have_http_status(:see_other)
      expect(proposal.reload).to be_rejected
    end

    it 'keeps an already decided proposal unchanged' do
      proposal.update!(status: :accepted)

      post "/p/#{proposal.public_token}/reject"

      expect(proposal.reload).to be_accepted
    end
  end

  describe 'a canceled proposal' do
    let(:proposal) { create(:proposal, status: :canceled, valid_until: 1.day.ago.to_date) }

    it 'displays the cancellation and removes the decision buttons' do
      proposal.account.update!(locale: 'pt_BR')
      get "/p/#{proposal.public_token}"

      expect(response.body).to include(I18n.t('pix.statuses.canceled', locale: :pt_BR))
      expect(response.body).not_to include('class="decision"')
    end

    it 'keeps the cancellation after an attempt to accept' do
      post "/p/#{proposal.public_token}/accept"

      expect(response).to have_http_status(:see_other)
      expect(proposal.reload).to be_canceled
    end
  end

  describe 'POST /p/:token/accept after the validity date' do
    let(:expired_proposal) { create(:proposal, valid_until: 1.day.ago.to_date) }

    it 'closes the proposal as expired instead of accepting it' do
      post "/p/#{expired_proposal.public_token}/accept"

      expect(response).to have_http_status(:see_other)
      expect(expired_proposal.reload).to be_expired
    end

    it 'hides the decision buttons and shows the expired status' do
      get "/p/#{expired_proposal.public_token}"

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include('class="decision"')
      expect(response.body).to include(
        I18n.t('proposals.preview.status.expired', locale: expired_proposal.account.locale)
      )
    end
  end
end
