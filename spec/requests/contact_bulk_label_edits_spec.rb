require 'rails_helper'

RSpec.describe 'Contact bulk label edits' do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:headers) { agent.create_new_auth_token }
  let(:path) { "/api/v1/accounts/#{account.id}/bulk_actions" }
  let(:label) { create(:label, account: account) }
  let(:contact) { create(:contact, account: account) }

  it 'adds and removes an account label and reports unavailable contacts individually' do
    foreign = create(:contact)
    contact.add_labels(['existing'])

    post path, params: { type: 'Contact', action_name: 'edit_labels', ids: [contact.id, foreign.id], labels: { add: [label.title] } },
               headers: headers, as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['payload']).to contain_exactly(
      { 'id' => contact.id, 'status' => 'updated' }, { 'id' => foreign.id, 'status' => 'unavailable' }
    )
    expect(contact.reload.label_list).to contain_exactly('existing', label.title)
    expect(foreign.reload.label_list).to be_empty

    post path, params: { type: 'Contact', action_name: 'edit_labels', ids: [contact.id], labels: { remove: [label.title] } },
               headers: headers, as: :json

    expect(response).to have_http_status(:ok)
    expect(contact.reload.label_list).to contain_exactly('existing')
  end

  it 'rejects oversized selections, ambiguous operations and labels from another account' do
    foreign_label = create(:label)
    params = { type: 'Contact', action_name: 'edit_labels', ids: [contact.id], labels: { add: [foreign_label.title] } }

    post path, params: params, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)

    post path, params: params.merge(ids: (1..101).to_a, labels: { add: [label.title] }), headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)

    post path, params: params.merge(labels: { add: [label.title], remove: [label.title] }), headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(contact.reload.label_list).to be_empty
  end
end
