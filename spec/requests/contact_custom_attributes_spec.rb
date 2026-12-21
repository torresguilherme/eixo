require 'rails_helper'

RSpec.describe 'Contact multi-selection attributes' do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:headers) { agent.create_new_auth_token }
  let(:definition) do
    create(:custom_attribute_definition, account: account, attribute_model: :contact_attribute, attribute_display_type: :multi_list,
                                         attribute_key: 'services', attribute_values: %w[sales support])
  end
  let(:path) { "/api/v1/accounts/#{account.id}/contacts" }
  let(:contact) { create(:contact, :with_email, account: account, custom_attributes: { 'legacy' => 'preserved' }) }

  it 'keeps historical values and rejects invalid options when saving a field' do
    definition
    patch "#{path}/#{contact.id}", params: { custom_attributes: { services: %w[sales support] } }, headers: headers, as: :json
    expect(response).to have_http_status(:success)

    patch "#{path}/#{contact.id}", params: { custom_attributes: { services: ['finance'] } }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(contact.reload.custom_attributes).to eq('legacy' => 'preserved', 'services' => %w[sales support])
  end

  it 'applies the same multi-selection filter in contact segments and exports' do
    contact.update!(custom_attributes: { 'services' => ['sales'] })
    other = create(:contact, :with_email, account: account, custom_attributes: { 'services' => ['support'] })
    definition
    filter = { attribute_key: 'services', attribute_model: 'custom_attributes', filter_operator: 'equal_to', values: ['sales'] }

    post "#{path}/filter", params: { payload: [filter] }, headers: headers, as: :json
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([contact.id])

    negated = filter.merge(filter_operator: 'not_equal_to')
    post "#{path}/filter", params: { payload: [negated] }, headers: headers, as: :json
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([other.id])

    selection = DataExports::ContactSelection.new(account: account, user: agent, options: { payload: [filter.stringify_keys] })
    expect(selection.validate!.contacts.pluck(:id)).to eq([contact.id])
  end
end
