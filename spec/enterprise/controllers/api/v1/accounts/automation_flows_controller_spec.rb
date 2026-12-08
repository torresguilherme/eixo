require 'rails_helper'

RSpec.describe 'Automation Flows API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:headers) { administrator.create_new_auth_token }

  before { account.enable_features!('crm_pipeline') }

  def step_params
    [
      { kind: 'action', payload: { action_name: 'create_task', action_params: ['Follow up'] } },
      { kind: 'wait', payload: { minutes: 60 } }
    ]
  end

  describe 'GET /api/v1/accounts/{account.id}/automation_flows' do
    let!(:flow) { create(:automation_flow, account: account, event_name: 'deal_created') }

    it 'lists the flows of the account with their steps' do
      get "/api/v1/accounts/#{account.id}/automation_flows", headers: headers

      expect(response).to have_http_status(:success)
      payload = response.parsed_body['payload']
      expect(payload.pluck('id')).to eq([flow.id])
      expect(payload.first).to include('event_name' => 'deal_created', 'steps' => [])
    end

    it 'forbids an agent' do
      get "/api/v1/accounts/#{account.id}/automation_flows", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/automation_flows' do
    it 'creates a flow with ordered steps' do
      expect do
        post "/api/v1/accounts/#{account.id}/automation_flows",
             params: { automation_flow: { name: 'Onboard', event_name: 'deal_created', steps: step_params } },
             headers: headers
      end.to change(AutomationFlow, :count).by(1)

      expect(response).to have_http_status(:success)
      body = response.parsed_body['payload']
      expect(body['name']).to eq('Onboard')
      expect(body['steps'].map { |s| s['kind'] }).to eq(%w[action wait])
      expect(body['steps'].map { |s| s['position'] }).to eq([0, 1])
    end

    it 'rejects an unsupported action step' do
      post "/api/v1/accounts/#{account.id}/automation_flows",
           params: { automation_flow: { name: 'Bad', event_name: 'deal_created', steps: [{ kind: 'action', payload: { action_name: 'explode' } }] } },
           headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'keeps the canvas coordinates of a step' do
      steps = [
        { kind: 'message', payload: { content: 'Hi', content_type: 'text' }, position_x: 120, position_y: 240 },
        { kind: 'wait', payload: { minutes: 60 } }
      ]

      post "/api/v1/accounts/#{account.id}/automation_flows",
           params: { automation_flow: { name: 'Placed', event_name: 'deal_created', steps: steps } },
           headers: headers

      expect(response).to have_http_status(:success)
      placed = response.parsed_body['payload']['steps'].first
      expect(placed['position_x']).to eq(120)
      expect(placed['position_y']).to eq(240)
      # A step the user never moved has no coordinates and falls back to client-side layout.
      unplaced = response.parsed_body['payload']['steps'].last
      expect(unplaced['position_x']).to be_nil
    end

    it 'creates a flow with an if step and keeps the branch steps' do
      steps = [
        {
          kind: 'if',
          payload: {
            conditions: [{ attribute_key: 'deal_value', filter_operator: 'is_greater_than', values: ['1000'] }],
            then: [{ kind: 'action', payload: { action_name: 'create_task', action_params: ['High'] } }],
            else: [{ kind: 'action', payload: { action_name: 'create_task', action_params: ['Low'] } }]
          }
        }
      ]

      post "/api/v1/accounts/#{account.id}/automation_flows",
           params: { automation_flow: { name: 'Branchy', event_name: 'deal_created', steps: steps } },
           headers: headers

      expect(response).to have_http_status(:success)
      if_step = response.parsed_body['payload']['steps'].first
      expect(if_step['kind']).to eq('if')
      expect(if_step['payload']['then'].first['payload']['action_name']).to eq('create_task')
      expect(if_step['payload']['else'].first['payload']['action_params']).to eq(['Low'])
    end

    it 'rejects an if step without conditions' do
      steps = [{ kind: 'if', payload: { conditions: [], then: [], else: [] } }]

      post "/api/v1/accounts/#{account.id}/automation_flows",
           params: { automation_flow: { name: 'Bad', event_name: 'deal_created', steps: steps } },
           headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'creates a flow with conversational message and ask steps' do
      steps = [
        { kind: 'message', payload: { content: 'Welcome!', content_type: 'text' } },
        { kind: 'ask', payload: { content: 'Budget?', content_type: 'input_select',
                                  items: [{ title: 'Up to 5k', value: '5k' }],
                                  target: { scope: 'variable', name: 'budget' } } }
      ]

      post "/api/v1/accounts/#{account.id}/automation_flows",
           params: { automation_flow: { name: 'Qualify', event_name: 'conversation_created', steps: steps } },
           headers: headers

      expect(response).to have_http_status(:success)
      body = response.parsed_body['payload']
      expect(body['steps'].map { |s| s['kind'] }).to eq(%w[message ask])
      expect(body['steps'].last['payload']['target']).to include('scope' => 'variable', 'name' => 'budget')
    end

    it 'rejects an ask step without a target' do
      steps = [{ kind: 'ask', payload: { content: 'Budget?', content_type: 'text' } }]

      post "/api/v1/accounts/#{account.id}/automation_flows",
           params: { automation_flow: { name: 'Bad', event_name: 'conversation_created', steps: steps } },
           headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PATCH /api/v1/accounts/{account.id}/automation_flows/{id}' do
    let(:flow) { create(:automation_flow, account: account, event_name: 'deal_created') }

    it 'replaces the whole step list' do
      patch "/api/v1/accounts/#{account.id}/automation_flows/#{flow.id}",
            params: { automation_flow: { steps: step_params } }, headers: headers

      expect(response).to have_http_status(:success)
      expect(flow.steps.reload.map(&:kind)).to eq(%w[action wait])
    end

    it 'can deactivate the flow' do
      patch "/api/v1/accounts/#{account.id}/automation_flows/#{flow.id}",
            params: { automation_flow: { active: false } }, headers: headers

      expect(response).to have_http_status(:success)
      expect(flow.reload).not_to be_active
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/automation_flows/{id}' do
    let!(:flow) { create(:automation_flow, account: account, event_name: 'deal_created') }

    it 'removes the flow' do
      expect do
        delete "/api/v1/accounts/#{account.id}/automation_flows/#{flow.id}", headers: headers
      end.to change(AutomationFlow, :count).by(-1)

      expect(response).to have_http_status(:success)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/automation_flows/{id}/simulate' do
    let(:flow) do
      create(:automation_flow, account: account, event_name: 'deal_created', steps_attributes: [
               { kind: 'message', payload: { 'content' => 'Hi', 'content_type' => 'text' } }
             ])
    end

    it 'returns the walk trace without persisting a run or sending a message' do
      expect do
        post "/api/v1/accounts/#{account.id}/automation_flows/#{flow.id}/simulate", headers: headers
      end.not_to(change { [account.automation_flow_runs.count, Message.count] })

      expect(response).to have_http_status(:success)
      body = response.parsed_body
      expect(body['status']).to eq('completed')
      expect(body['trace'].pluck('kind')).to eq(['message'])
    end

    it 'scores an if step against the given deal' do
      branchy = create(:automation_flow, account: account, event_name: 'deal_created', steps_attributes: [
                         { kind: 'if', payload: {
                           'conditions' => [{ 'attribute_key' => 'deal_value', 'filter_operator' => 'is_greater_than', 'values' => 1000 }],
                           'then' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'add_label', 'action_params' => ['big'] } }],
                           'else' => []
                         } }
                       ])
      deal = create(:deal, account: account, value: 9000)

      post "/api/v1/accounts/#{account.id}/automation_flows/#{branchy.id}/simulate",
           params: { deal_id: deal.id }, headers: headers

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['trace'].first['outcome']).to eq('branch:then')
    end

    it 'forbids an agent' do
      post "/api/v1/accounts/#{account.id}/automation_flows/#{flow.id}/simulate",
           headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
