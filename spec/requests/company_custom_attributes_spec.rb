require 'rails_helper'

RSpec.describe 'Company custom attributes' do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:headers) { agent.create_new_auth_token }
  let(:company) { create(:company, account: account, name: 'Aurora Commercial', custom_attributes: { 'legacy' => 'preserved' }) }
  let(:path) { "/api/v1/accounts/#{account.id}/companies" }
  let(:definition) do
    create(:custom_attribute_definition, account: account, attribute_model: :company_attribute, attribute_display_type: :multi_list,
                                         attribute_key: 'services', attribute_values: %w[sales support])
  end

  before { account.enable_features!('companies') }

  it 'merges valid selections and rejects values outside the definition' do
    definition
    patch "#{path}/#{company.id}", params: { company: { custom_attributes: { services: %w[sales support] } } }, headers: headers, as: :json
    expect(response).to have_http_status(:success)

    patch "#{path}/#{company.id}", params: { company: { custom_attributes: { services: ['finance'] } } }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(company.reload.custom_attributes).to eq('legacy' => 'preserved', 'services' => %w[sales support])
  end

  it 'combines the custom field filter with search and rejects a definition from another account' do
    company.update!(custom_attributes: { services: ['sales'] })
    create(:company, account: account, name: 'Aurora Support', custom_attributes: { services: ['support'] })
    query = { q: 'Aurora', custom_field_id: definition.id, custom_field_value: 'sales' }
    get "#{path}/search", params: query, headers: headers, as: :json
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([company.id])

    foreign = create(:custom_attribute_definition, attribute_model: :company_attribute, attribute_display_type: :multi_list,
                                                   attribute_key: 'services', attribute_values: ['sales'])
    get path, params: query.merge(custom_field_id: foreign.id), headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
  end
end
