require 'rails_helper'

# A conversation full of private content, and everybody who must not reach it: an agent of the same
# company who is not in its inbox, and the administrator of another company. The first group walks
# every conversation route the application has, so a new route is covered the day it is created.
RSpec.describe 'Conversation isolation', type: :request do
  let(:account) { create(:account) }
  let(:conversation) { create(:conversation, account: account, contact: create(:contact, account: account, name: 'Lia Prado')) }
  let(:inside) { create(:user, account: account).tap { |user| create(:inbox_member, inbox: conversation.inbox, user: user) } }
  let(:outside) { create(:user, account: account) }
  let(:stranger_account) { create(:account) }
  let(:stranger) { create(:user, :administrator, account: stranger_account) }
  let(:message) { create(:message, :with_attachment, account: account, inbox: conversation.inbox, conversation: conversation, content: 'SEGREDO-A') }
  let(:own_deal) do
    create(:deal, account: account, assignee: outside, contact: conversation.contact).tap do |deal|
      create(:deal_conversation, account: account, deal: deal, conversation: conversation)
    end
  end

  before do
    [account, stranger_account].each { |item| item.enable_features!('crm_pipeline', 'proposals', 'pix', 'companies') }
    message
    create(:message, account: account, inbox: conversation.inbox, conversation: conversation, private: true, message_type: :outgoing,
                     content: 'SEGREDO-B nota')
    conversation.update!(additional_attributes: { mail_subject: 'SEGREDO-C' }, custom_attributes: { pedido: 'SEGREDO-D' })
    conversation.update_labels('segredo-e')
    own_deal
  end

  def self.conversation_routes
    Rails.application.routes.routes.flat_map do |route|
      path = route.path.spec.to_s.sub('(.:format)', '')
      next [] unless path.match?(%r{\A/api/v\d/accounts/:account_id/conversations/:(id|conversation_id)})

      route.verb.split('|').map { |verb| [verb, path] }
    end.uniq
  end

  def fill(path, account_id)
    first, rest = path.sub(':account_id', account_id.to_s).split('/conversations/:', 2)
    tail = rest.sub(/\A(conversation_)?id/, '')
    "#{first}/conversations/#{conversation.display_id}#{tail.gsub(/:\w+/, message.id.to_s)}"
  end

  def send_request(verb, path, user)
    process(verb.downcase.to_sym, path, headers: user.create_new_auth_token, as: :json, params: { content: 'INVASAO', status: 'resolved' })
    response
  end

  def snapshot
    conversation.reload.attributes.merge('messages' => conversation.messages.order(:id).pluck(:id, :content), 'labels' => conversation.label_list,
                                         'people' => conversation.conversation_participants.pluck(:user_id))
  end

  describe 'every route of a conversation' do
    it 'covers the routes that exist' do
      expect(self.class.superclass.conversation_routes.size).to be > 40
    end

    # `direct_uploads` only stores a file nobody can see yet; it reads and changes nothing.
    conversation_routes.reject { |_, path| path.end_with?('direct_uploads') }.each do |verb, path|
      it "#{verb} #{path.split(':account_id/').last} is closed" do
        before = snapshot
        statuses = [send_request(verb, fill(path, account.id), outside), send_request(verb, fill(path, account.id), stranger),
                    send_request(verb, fill(path, stranger_account.id), stranger)].map { |answer| [answer.status, answer.body[/SEGREDO|segredo-e/]] }
        expect(statuses.map(&:first) - [401, 403, 404]).to be_empty, statuses.inspect
        expect(statuses.filter_map(&:last)).to be_empty
        expect(snapshot).to eq(before)
      end
    end
  end

  describe 'lists, searches and other modules' do
    def listing_paths
      contact = conversation.contact_id
      ['conversations?status=all', 'conversations?status=all&q=SEGREDO', "conversations?status=all&inbox_id=#{conversation.inbox_id}",
       'conversations?status=all&labels[]=segredo-e', 'conversations/meta?status=all', 'conversations/unread_counts',
       'conversations/search?q=SEGREDO', 'search?q=SEGREDO', 'search/messages?q=SEGREDO', 'search/conversations?q=Lia', 'notifications',
       "contacts/#{contact}/conversations", "contacts/#{contact}/attachments", "contacts/#{contact}/history",
       "contacts/#{contact}/commercial_context?conversation_id=#{conversation.display_id}", "contacts/#{contact}/ai_memory",
       "deals/#{own_deal.id}/timeline", "deals/#{own_deal.id}/deal_conversations", 'data_exports']
    end

    def bodies_for(user)
      headers = user.create_new_auth_token
      listing_paths.index_with do |path|
        get "/api/v1/accounts/#{account.id}/#{path}", headers: headers
        response.body
      end
    end

    it 'shows nothing of it to an agent outside the inbox' do
      expect(bodies_for(outside).select { |_, body| body.include?('SEGREDO') }.keys).to be_empty
    end

    it 'shows it to an agent of the inbox, so the check above is a real one' do
      expect(bodies_for(inside).count { |_, body| body.include?('SEGREDO') }).to be >= 6
    end

    it 'shows nothing at all to another company' do
      headers = stranger.create_new_auth_token
      listing_paths.each do |path|
        get "/api/v1/accounts/#{account.id}/#{path}", headers: headers
        expect(response.status).to be_in([401, 404]), path
      end
    end

    it 'finds nothing with the filter builder' do
      payload = [{ attribute_key: 'status', filter_operator: 'equal_to', values: ['all'], query_operator: nil }]
      count = lambda do |user|
        post "/api/v1/accounts/#{account.id}/conversations/filter", params: { payload: payload }, headers: user.create_new_auth_token, as: :json
        expect(response).to have_http_status(:success)
        response.parsed_body['payload'].size
      end
      expect(count.call(outside)).to eq(0)
      expect(count.call(inside)).to eq(1)
    end

    it 'does not change it through a bulk action, nor link it to a deal' do
      headers = outside.create_new_auth_token
      perform_enqueued_jobs do
        change = { type: 'Conversation', ids: [conversation.display_id], fields: { status: 'resolved' } }
        post "/api/v1/accounts/#{account.id}/bulk_actions", params: change, headers: headers, as: :json
      end
      expect(conversation.reload).to be_open
      deal = create(:deal, account: account, assignee: outside)
      post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations", params: { conversation_id: conversation.id }, headers: headers
      expect(response).to have_http_status(:not_found)
    end

    it 'closes right after the agent leaves the inbox' do
      headers = inside.create_new_auth_token
      path = "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}/messages"
      get path, headers: headers
      expect(response).to have_http_status(:success)
      conversation.inbox.inbox_members.where(user: inside).destroy_all
      get path, headers: headers
      expect(response).to have_http_status(:unauthorized)
    end
  end

  it 'keeps old notifications of someone who left the inbox from telling what is said there' do
    create(:notification, account: account, user: inside, notification_type: 'conversation_assignment', primary_actor: conversation)
    conversation.inbox.inbox_members.where(user: inside).destroy_all
    get "/api/v1/accounts/#{account.id}/notifications", headers: inside.create_new_auth_token
    expect(response).to have_http_status(:success)
    expect(response.body).not_to include('SEGREDO')
  end

  describe 'live events' do
    def tokens_for(event, **data)
      sent = []
      allow(ActionCableBroadcastJob).to receive(:perform_later) { |tokens, _, _, **contact| sent.concat(tokens, contact[:widget_members].to_a) }
      ActionCableListener.instance.public_send(event, Events::Base.new(event.to_s, Time.zone.now, data))
      sent
    end

    it 'reach the inbox and the administrators, never the rest nor another company' do
      administrator = create(:user, :administrator, account: account)
      note = conversation.messages.find_by(private: true)
      inside
      sent = tokens_for(:message_created, message: note) + tokens_for(:conversation_updated, conversation: conversation) +
             tokens_for(:conversation_typing_on, conversation: conversation, user: administrator, is_private: true)
      expect(sent).to include(inside.pubsub_token, administrator.pubsub_token)
      expect(sent).not_to include(outside.pubsub_token)
      expect(sent).not_to include(stranger.pubsub_token)
      expect(sent).not_to include("account_#{account.id}")
    end

    it 'does not send a private note to the customer' do
      note = conversation.messages.find_by(private: true)
      expect(tokens_for(:message_created, message: note)).not_to include(conversation.contact_inbox.pubsub_token)
    end
  end
end
