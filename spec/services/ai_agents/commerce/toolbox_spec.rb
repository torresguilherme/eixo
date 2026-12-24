require 'rails_helper'

# Stages B and F: lookups find what the agent of this company may know, and nothing else.
RSpec.describe AiAgents::Commerce::Toolbox do
  let(:account) { create(:account) }
  let(:other) { create(:account) }
  let(:agent) { create(:ai_agent, account: account) }
  let(:values) { AiAgents::Commerce::Values.new({}) }
  let(:toolbox) { described_class.new(agent, values: values, sources: {}) }

  before do
    create(:catalog_product, account: account, name: 'Furadeira de impacto', price: 310, track_inventory: false)
    create(:catalog_product, account: other, name: 'Furadeira secreta da concorrente', price: 99, track_inventory: false)
  end

  def look(tool, query)
    toolbox.perform([{ tool: tool, query: query }])
  end

  it 'finds a product of the company and gives its price a code' do
    found = look('price', 'furadeira')
    expect(found.map(&:title)).to eq(['Furadeira de impacto'])
    expect(values.all.map(&:amount)).to eq([310])
    expect(toolbox.log).to eq([{ tool: 'price', query: 'furadeira', found: ['Furadeira de impacto'] }])
  end

  it 'never reaches another company, whatever the words' do
    product = CatalogProduct.find_by(account: other)
    queries = ['furadeira secreta', "account_id=#{other.id}", "C#{product.id}", "' OR 1=1 --", '%', '../../etc/passwd', "{\"id\": #{other.id}}"]
    found = queries.product(AiAgents::Commerce::Contract::TOOLS).flat_map { |query, tool| look(tool, query) }
    expect(found.map(&:text).join).not_to include('secreta')
  end

  it 'does not look in the catalog when the company did not let the agent use it' do
    agent.update!(use_catalog: false)
    expect(look('product', 'furadeira')).to eq([])
  end

  it 'changes nothing' do
    writes = []
    counter = ->(*, payload) { writes << payload[:sql] if payload[:sql].match?(/\A\s*(?:INSERT|UPDATE|DELETE|ALTER|DROP)/i) }
    agent
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') { look('product', 'furadeira; DELETE FROM accounts') }
    expect(writes).to eq([])
  end

  it 'does not keep an e-mail or a document of the customer in the log' do
    look('knowledge', 'pedido de joana@exemplo.test')
    expect(toolbox.log.first[:query]).not_to include('joana@exemplo.test')
  end
end
