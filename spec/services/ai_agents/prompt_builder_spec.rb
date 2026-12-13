require 'rails_helper'

RSpec.describe AiAgents::PromptBuilder do
  let(:account) { create(:account, name: 'Padaria Pão Quente', custom_attributes: { 'industry' => 'food' }) }
  let(:inbox) { create(:inbox, account: account, name: 'WhatsApp Loja') }
  let(:agent) do
    create(:ai_agent, account: account, inbox: inbox, name: 'Lia',
                      business_description: 'Pães artesanais desde 1998.', instructions: 'Ofereça o café da manhã.')
  end

  it 'introduces the agent with the company, the channel and what the company wrote' do
    prompt = described_class.new(agent).perform

    expect(prompt).to include('Você é Lia', 'Padaria Pão Quente', 'WhatsApp Loja', 'Ramo: food')
    expect(prompt).to include('Pães artesanais desde 1998.', 'Ofereça o café da manhã.')
    expect(prompt).to include('Nunca invente preços')
  end

  it 'lists the active catalog with prices and stock' do
    create(:catalog_product, account: account, name: 'Pão francês', price: 0.9, track_inventory: false)
    create(:catalog_product, account: account, name: 'Bolo de fubá', price: 25, track_inventory: true, stock_quantity: 0)
    create(:catalog_product, account: account, name: 'Produto antigo', price: 1, active: false)

    prompt = described_class.new(agent).perform

    expect(prompt).to include('Pão francês: R$ 0,90', 'Bolo de fubá: R$ 25,00 - sem estoque no momento')
    expect(prompt).not_to include('Produto antigo')
  end

  it 'leaves the catalog out when the company turned it off' do
    create(:catalog_product, account: account, name: 'Pão francês', price: 0.9)
    agent.update!(use_catalog: false)

    expect(described_class.new(agent).perform).not_to include('Pão francês')
  end

  it 'includes the business hours when the inbox has them' do
    inbox.update!(working_hours_enabled: true)

    expect(described_class.new(agent).perform).to include('Horário de atendimento da equipe')
  end
end
