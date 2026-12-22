require 'rails_helper'

RSpec.describe 'Deal custom attributes' do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:deal) { create(:deal, account: account, custom_attributes: { 'legacy_code' => 'old-value' }) }
  let(:path) { "/api/v1/accounts/#{account.id}/deals/#{deal.id}" }
  let(:definitions_path) { "/api/v1/accounts/#{account.id}/custom_attribute_definitions" }

  before { account.enable_features!('crm_pipeline') }

  it 'only allows account administrators to create typed deal definitions' do
    definition = {
      attribute_key: 'interests', attribute_model: 3, attribute_display_type: 8,
      attribute_display_name: 'Interests', attribute_values: %w[sales support]
    }
    post definitions_path, params: { custom_attribute_definition: definition }, headers: agent.create_new_auth_token, as: :json
    expect(response).to have_http_status(:unauthorized)

    post definitions_path, params: { custom_attribute_definition: definition }, headers: admin.create_new_auth_token, as: :json
    expect(response.parsed_body).to include('attribute_model' => 'deal_attribute', 'attribute_display_type' => 'multi_list')
  end

  it 'validates multiple choices and merges separate updates without replacing other values' do
    create(:custom_attribute_definition, account: account, attribute_model: :deal_attribute, attribute_display_type: :multi_list,
                                         attribute_key: 'interests', attribute_values: %w[sales support])
    create(:custom_attribute_definition, account: account, attribute_model: :deal_attribute, attribute_display_type: :checkbox,
                                         attribute_key: 'renewal')
    headers = agent.create_new_auth_token

    patch path, params: { deal: { custom_attributes: { interests: %w[sales support] } } }, headers: headers, as: :json
    expect(response).to have_http_status(:success)

    patch path, params: { deal: { custom_attributes: { renewal: false } } }, headers: headers, as: :json
    expect(response).to have_http_status(:success)

    patch path, params: { deal: { custom_attributes: { interests: ['unknown'] } } }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(deal.reload.custom_attributes).to eq('legacy_code' => 'old-value', 'interests' => %w[sales support], 'renewal' => false)
  end

  it 'keeps values when an administrator removes an option or deletes a definition' do
    definition = create(:custom_attribute_definition, account: account, attribute_model: :deal_attribute, attribute_display_type: :list,
                                                      attribute_key: 'service_type', attribute_values: %w[basic premium])
    deal.update!(custom_attributes: { service_type: 'premium' })

    definition.update!(attribute_values: ['basic'])
    expect(deal.update(name: 'Still editable')).to be(true)
    definition.destroy!
    expect(deal.reload.custom_attributes).to eq('service_type' => 'premium')
  end

  it 'uses only this account’s field definitions on record updates' do
    create(:custom_attribute_definition, attribute_model: :deal_attribute, attribute_display_type: :checkbox,
                                         attribute_key: 'legacy_code')

    patch path, params: { deal: { custom_attributes: { legacy_code: 'still-a-string' } } }, headers: agent.create_new_auth_token, as: :json
    expect(response).to have_http_status(:success)
    expect(deal.reload.custom_attributes).to include('legacy_code' => 'still-a-string')
  end

  it 'matches a member of a multi-selection field and saves the same filter on a view' do
    definition = create(:custom_attribute_definition, account: account, attribute_model: :deal_attribute, attribute_display_type: :multi_list,
                                                      attribute_key: 'interests', attribute_values: %w[sales support])
    deal.update!(custom_attributes: { interests: %w[sales support] })
    create(:deal, account: account, custom_attributes: { interests: ['support'] })
    headers = agent.create_new_auth_token
    account_path = "/api/v1/accounts/#{account.id}"

    get "#{account_path}/deals", params: { custom_field_id: definition.id, custom_field_value: 'sales' }, headers: headers.dup, as: :json
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([deal.id])

    query = { customFieldId: definition.id, customFieldValue: 'sales' }
    post "#{account_path}/custom_filters", params: { custom_filter: { name: 'Sales', filter_type: 'deal', query: query } },
                                           headers: headers, as: :json
    expect(response).to have_http_status(:success)
    expect(response.parsed_body['query']).to eq(query.stringify_keys)

    definition.destroy!
    get "#{account_path}/deals", params: { custom_field_id: definition.id, custom_field_value: 'sales' }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'matches numeric fields stored as numbers and prevents cross-account definition lookups' do
    definitions = account.custom_attribute_definitions
    definition = definitions.create!(attribute_model: :deal_attribute, attribute_display_type: :number,
                                     attribute_key: 'capacity', attribute_display_name: 'Capacity')
    foreign = create(:custom_attribute_definition, attribute_model: :deal_attribute, attribute_display_type: :number,
                                                   attribute_key: 'capacity')
    deal.update!(custom_attributes: { capacity: 10 })
    headers = agent.create_new_auth_token
    list_path = "/api/v1/accounts/#{account.id}/deals"

    get list_path, params: { custom_field_id: definition.id, custom_field_value: '10.0' }, headers: headers, as: :json
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([deal.id])

    get list_path, params: { custom_field_id: foreign.id, custom_field_value: '10' }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
  end
end
