require 'rails_helper'

RSpec.describe 'AI attendance of a conversation', type: :request do
  let(:account) { create(:account, locale: 'pt_BR') }
  let(:inbox) { create(:inbox, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, assignee: nil) }
  let(:member) { create(:user, account: account, role: :agent, name: 'Caio') }
  let(:outsider) { create(:user, account: account, role: :agent) }
  let(:url) { "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}/ai_attendance" }

  def change(state, user: member)
    put url, params: { state: state }, headers: user.create_new_auth_token, as: :json
  end

  context 'with an agent on the channel' do
    before do
      create(:ai_agent, account: account, inbox: inbox, name: 'Jota')
      create(:inbox_member, inbox: inbox, user: member)
    end

    it 'moves the conversation between the agent and the team, on the record and once per click' do
      get url, headers: member.create_new_auth_token, as: :json
      expect(response.parsed_body).to include('available' => true, 'state' => 'agent', 'agent_name' => 'Jota', 'resume_after_close' => false)

      %w[team team agent off].each do |state|
        perform_enqueued_jobs(only: Conversations::ActivityMessageJob) { change(state) }
        expect(response.parsed_body['state']).to eq(state)
      end
      expect(conversation.messages.activity.order(:id).pluck(:content)).to match(
        [a_string_starting_with('Caio assumiu'), a_string_starting_with('Caio devolveu'), a_string_starting_with('Caio desativou')]
      )
    end

    it 'stops the Salesbot that waited for an answer' do
      account.enable_features!('crm_pipeline')
      run = create(:automation_flow_run, account: account, conversation: conversation, deal: nil, status: :waiting,
                                         automation_flow: create(:automation_flow, account: account))
      change('team')
      expect(run.reload).to have_attributes(status: 'skipped', skip_reason: 'agent_replied')
    end

    it 'refuses who cannot see the conversation and an unknown state' do
      change('team', user: outsider)
      expect(response).to have_http_status(:unauthorized)
      change('anything')
      expect(response).to have_http_status(:unprocessable_content)
      expect(conversation.reload.additional_attributes).not_to include('ai_agent_handed_off')
    end
  end

  it 'has nothing to offer on a channel without an agent' do
    admin = create(:user, account: account, role: :administrator)
    get url, headers: admin.create_new_auth_token, as: :json
    expect(response.parsed_body).to eq('available' => false)
    change('team', user: admin)
    expect(response).to have_http_status(:not_found)
  end
end
