require 'rails_helper'

RSpec.describe 'Contact commercial context, history and message refs', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:colleague) { create(:user, account: account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:stage) do
    create(:pipeline_stage, account: account, pipeline: create(:pipeline, account: account), stage_type: 'open', position: 1)
  end
  let!(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }
  let!(:mine) do
    create(:deal, account: account, pipeline: stage.pipeline, pipeline_stage: stage, contact: contact, assignee: agent, value: 1800)
  end
  let!(:theirs) do
    create(:deal, account: account, pipeline: stage.pipeline, pipeline_stage: stage, contact: contact, assignee: colleague, value: 900)
  end
  let!(:their_proposal) { create(:proposal, account: account, deal: theirs, contact: contact, status: 'sent', sent_at: 1.day.ago) }
  let!(:their_charge) { create(:pix_charge, account: account, deal: theirs, contact: contact, amount: 900) }
  let!(:my_charge) { create(:pix_charge, account: account, deal: mine, contact: contact, amount: 500) }
  let!(:their_task) { create(:crm_task, account: account, deal: theirs, contact: contact, assignee: colleague, created_by: colleague) }

  before do
    account.enable_features!('crm_pipeline', 'proposals', 'pix', 'finance')
    create(:inbox_member, inbox: inbox, user: agent)
  end

  def context_for(user, **params)
    get "/api/v1/accounts/#{account.id}/contacts/#{contact.id}/commercial_context", params: params, headers: user.create_new_auth_token
    response.parsed_body['payload']
  end

  def history_for(user, **params)
    get "/api/v1/accounts/#{account.id}/contacts/#{contact.id}/history", params: params, headers: user.create_new_auth_token
    response.parsed_body
  end

  describe 'commercial context' do
    it 'lists every deal of the contact for an administrator and keeps each deal apart' do
      payload = context_for(administrator, deal_id: mine.id)
      expect(payload['deals'].pluck('id')).to contain_exactly(mine.id, theirs.id)
      expect(payload['active_deal_id']).to eq(mine.id)
      expect(payload['active']['pix_charges'].pluck('id')).to eq([my_charge.id])
      expect(payload['active']['proposals']).to be_empty
    end

    it 'switches to another deal on request' do
      payload = context_for(administrator, deal_id: theirs.id)
      expect(payload['active']['proposals'].pluck('id')).to eq([their_proposal.id])
      expect(payload['active']['pix_charges'].pluck('id')).to eq([their_charge.id])
      expect(payload['active']['tasks']['next']['id']).to eq(their_task.id)
    end

    it 'starts on the open deal explicitly linked to the conversation' do
      create(:deal_conversation, account: account, deal: theirs, conversation: conversation)
      expect(context_for(administrator, conversation_id: conversation.display_id)['active_deal_id']).to eq(theirs.id)
    end

    it 'shows an agent every deal while visibility is open to all' do
      expect(context_for(agent)['deals'].pluck('id')).to contain_exactly(mine.id, theirs.id)
    end

    it 'tells whether the member may complete the next task' do
      payload = context_for(agent, deal_id: theirs.id)
      expect(payload['active']['tasks']['next']['can_update']).to be(false)
      expect(context_for(colleague, deal_id: theirs.id)['active']['tasks']['next']['can_update']).to be(true)
    end

    context 'when each agent only sees their own deals' do
      before { account.update!(crm_deals_visibility: 'own') }

      it 'hides a colleague deal and everything tied to it, even when asked by id' do
        payload = context_for(agent, deal_id: theirs.id)
        expect(payload['deals'].pluck('id')).to eq([mine.id])
        expect(payload['active_deal_id']).to eq(mine.id)
        expect(payload['active']['pix_charges'].pluck('id')).to eq([my_charge.id])
      end

      it 'keeps administrators seeing both deals' do
        expect(context_for(administrator)['deals'].pluck('id')).to contain_exactly(mine.id, theirs.id)
      end
    end

    it 'returns no deals and a create step when the CRM module is off' do
      account.disable_features!('crm_pipeline')
      payload = context_for(administrator)
      expect(payload['deals']).to eq([])
      expect(payload['next_step']['code']).to eq('crm_disabled')
    end

    it 'leaves out Pix charges when the Pix module is off' do
      account.disable_features!('pix')
      expect(context_for(administrator, deal_id: mine.id)['active']['pix_charges']).to eq([])
    end

    it 'refuses a contact from another account' do
      other_account = create(:account)
      stranger = create(:contact, account: other_account)
      get "/api/v1/accounts/#{account.id}/contacts/#{stranger.id}/commercial_context", headers: administrator.create_new_auth_token
      expect(response).to have_http_status(:not_found)
    end

    it 'refuses a member of another account' do
      outsider = create(:user, :administrator, account: create(:account))
      get "/api/v1/accounts/#{account.id}/contacts/#{contact.id}/commercial_context", headers: outsider.create_new_auth_token
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'history' do
    it 'pages through every event once, newest first, with stable keys' do
      create_list(:note, 7, account: account, contact: contact, user: administrator)
      keys = []
      cursor = nil
      pages = 0
      loop do
        body = history_for(administrator, per_page: 4, before: cursor)
        keys.concat(body['payload'].pluck('key'))
        stamps = body['payload'].pluck('at')
        expect(stamps).to eq(stamps.sort.reverse)
        cursor = body['meta']['next_cursor']
        pages += 1
        break if cursor.nil? || pages > 20
      end
      expect(keys).to eq(keys.uniq)
      expect(keys.count { |key| key.start_with?('note_created:') }).to eq(7)
      expect(keys).to include("deal_created:#{mine.id}", "proposal_sent:#{their_proposal.id}", "pix_created:#{their_charge.id}")
    end

    it 'filters by category' do
      keys = history_for(administrator, categories: 'finance')['payload'].pluck('key')
      expect(keys).to contain_exactly("pix_created:#{their_charge.id}", "pix_created:#{my_charge.id}")
    end

    it 'leaves a hidden colleague deal out of an agent history' do
      account.update!(crm_deals_visibility: 'own')
      keys = history_for(agent)['payload'].pluck('key')
      expect(keys).to include("deal_created:#{mine.id}", "pix_created:#{my_charge.id}")
      hidden = [/\Adeal_\w+:#{theirs.id}\z/, /\Aproposal_\w+:#{their_proposal.id}\z/,
                /\Apix_\w+:#{their_charge.id}\z/, /\Atask_\w+:#{their_task.id}\z/]
      expect(keys.select { |key| hidden.any? { |pattern| key.match?(pattern) } }).to be_empty
    end

    it 'only shows conversations from inboxes the agent belongs to' do
      hidden_inbox = create(:inbox, account: account)
      hidden = create(:conversation, account: account, inbox: hidden_inbox, contact: contact)
      keys = history_for(agent, categories: 'conversations')['payload'].pluck('key')
      expect(keys).to include("conversation_started:#{conversation.id}")
      expect(keys).not_to include("conversation_started:#{hidden.id}")
    end

    it 'pages the latest public message without including a private note or an older message' do
      older = create(:message, account: account, inbox: inbox, conversation: conversation, created_at: 2.minutes.ago)
      latest = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming)
      create(:message, account: account, inbox: inbox, conversation: conversation, private: true)

      body = history_for(agent, categories: 'conversations')
      expect(body['payload'].pluck('key')).to include("last_message:#{latest.id}")
      expect(body['payload'].pluck('key')).not_to include("last_message:#{older.id}")
    end

    it 'hides a charge and its receipt when only the proposal links them to a hidden deal' do
      account.update!(crm_deals_visibility: 'own')
      charge = create(:pix_charge, account: account, contact: contact, proposal: their_proposal)
      entry = create(:finance_transaction, account: account, finance_account: create(:finance_account, account: account),
                                           contact: contact, pix_charge: charge, kind: :income, status: :paid)

      keys = history_for(agent)['payload'].pluck('key')
      expect(keys).not_to include("pix_created:#{charge.id}", "pix_recorded:#{entry.id}")
    end
  end

  describe 'message refs' do
    def refs_for(user)
      get "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}/commercial_refs", headers: user.create_new_auth_token
      response.parsed_body['payload']
    end

    def send_links
      create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing,
                       content: "Segue o Pix: https://app.example.com#{my_charge.public_path} e a proposta https://app.example.com#{their_proposal.public_path}")
    end

    it 'returns the live status of each linked record without touching the message' do
      message = send_links
      my_charge.confirm_payment!
      refs = refs_for(administrator)
      expect(refs).to contain_exactly(
        include('message_id' => message.id, 'type' => 'pix_charge', 'id' => my_charge.id, 'status' => 'paid', 'available' => true),
        include('message_id' => message.id, 'type' => 'proposal', 'id' => their_proposal.id, 'status' => 'sent', 'available' => true)
      )
      expect(message.reload.content).to include(my_charge.public_path)
    end

    it 'marks records of a hidden deal as unavailable instead of showing them' do
      message = send_links
      account.update!(crm_deals_visibility: 'own')
      refs = refs_for(agent)
      expect(refs.find { |ref| ref['type'] == 'proposal' }).to eq(
        'message_id' => message.id, 'type' => 'proposal', 'id' => their_proposal.id, 'available' => false
      )
    end

    it 'ignores links of a deleted record' do
      send_links
      their_proposal.destroy!
      expect(refs_for(administrator).pluck('type')).to eq(['pix_charge'])
    end

    it 'does not open a conversation of an inbox the agent is not in' do
      other = create(:conversation, account: account, inbox: create(:inbox, account: account), contact: contact)
      get "/api/v1/accounts/#{account.id}/conversations/#{other.display_id}/commercial_refs", headers: agent.create_new_auth_token
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'realtime' do
    it 'announces a paid charge with ids only' do
      charge = my_charge
      expect { charge.confirm_payment! }
        .to have_enqueued_job(ActionCableBroadcastJob)
        .with(["account_#{account.id}"], 'commercial.updated', { account_id: account.id, contact_id: contact.id, deal_id: mine.id })
        .at_least(:once) # the charge and the income it records
    end
  end
end
