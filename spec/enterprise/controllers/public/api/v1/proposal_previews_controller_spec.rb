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

    it 'returns not found for an unknown token' do
      get '/p/does-not-exist'

      expect(response).to have_http_status(:not_found)
    end
  end
end
