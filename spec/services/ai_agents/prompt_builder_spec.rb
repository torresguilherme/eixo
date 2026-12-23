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
    create(:catalog_product, account: account, name: 'Bolo de fubá', sku: 'BOLO-01', price: 25, track_inventory: true, stock_quantity: 0)
    create(:catalog_product, account: account, name: 'Bolo de milho', sku: 'BOLO-02', price: 30, track_inventory: true, stock_quantity: 1)
    create(:catalog_product, account: account, name: 'Produto antigo', price: 1, active: false)

    prompt = described_class.new(agent).perform

    expect(prompt).to include('Pão francês: R$ 0,90', 'Bolo de fubá: R$ 25,00 (SKU BOLO-01) - sem estoque no momento',
                              'Bolo de milho: R$ 30,00 (SKU BOLO-02) - em estoque no momento')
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

  it 'adds the company profile, the frequent questions and the rules it turned on' do
    agent.update!(settings: {
                    'address' => 'Rua das Flores, 10', 'payment_methods' => 'Pix e cartão',
                    'faq' => [{ 'question' => 'Abre domingo?', 'answer' => 'Sim, das 7h às 12h.' }],
                    'rules' => %w[one_question handoff_discount], 'tone' => 'formal', 'reply_length' => 'short',
                    'use_emojis' => false
                  })

    prompt = described_class.new(agent).perform

    expect(prompt).to include('Endereço: Rua das Flores, 10', 'Formas de pagamento: Pix e cartão')
    expect(prompt).to include('[F1] P: Abre domingo? R: Sim, das 7h às 12h.')
    expect(prompt).to include(AiAgents::Rules::RULES['one_question'], AiAgents::Rules::RULES['handoff_discount'])
    expect(prompt).not_to include(AiAgents::Rules::RULES['no_competitors'])
    expect(prompt).to include('"senhor" ou "senhora"', 'Não use emojis em nenhuma mensagem.')
    expect(prompt).to include('- Ofereça o café da manhã.')
  end

  it 'uses the default rules and a friendly tone for agents saved before settings existed' do
    prompt = described_class.new(agent).perform

    expect(prompt).to include(*AiAgents::Rules::DEFAULT_RULES.map { |key| AiAgents::Rules::RULES[key] })
    expect(prompt).to include('tratando o cliente por "você"', 'Pode usar no máximo dois emojis')
  end

  # The old default asked for the name "no começo da conversa"; the real model
  # then asked before (or instead of) answering.
  describe 'asking the name' do
    it 'answers first and asks only when needed, by default and for agents saved with the old rule' do
      agent.update_columns(settings: { 'rules' => %w[ask_name handoff_discount] }) # rubocop:disable Rails/SkipsModelValidations

      prompt = described_class.new(agent.reload).perform

      expect(prompt).to include(AiAgents::Rules::NAME_TIMINGS['when_useful'], AiAgents::Rules::RULES['handoff_discount'])
      expect(prompt).not_to include('No começo da conversa, pergunte o nome')
      expect(prompt).to include('Se você perguntou algo e o cliente não respondeu, não pergunte de novo')
    end

    it 'follows the timing the company chose' do
      agent.update!(settings: { 'name_timing' => 'never' })

      expect(described_class.new(agent).perform).to include(AiAgents::Rules::NAME_TIMINGS['never'])
    end
  end
end
