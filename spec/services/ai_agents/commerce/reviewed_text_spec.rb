require 'rails_helper'

RSpec.describe AiAgents::Commerce::ReviewedText do
  let(:account) { create(:account) }
  let(:source) { create(:ai_knowledge_source, account: account, name: 'entregas.csv') }

  def table(number, *rows)
    revision = create(:ai_knowledge_revision, account: account, ai_knowledge_source: source, number: number, status: 'ready')
    chunks = rows.each_with_index.map do |row, index|
      revision.chunks.create!(account_id: account.id, kind: 'row', position: index, sheet: 'Entregas', row_number: index + 2,
                              data: { 'headers' => ['cidade', 'frete (R$)'], 'values' => row }, search_text: row.join(' '))
    end
    CommercialRules::Suggestions.new(account).from_document(revision)
    chunks.first
  end

  def hidden?(chunk)
    described_class.new(account).covers?(chunk)
  end

  it 'keeps the agent reading a new table when nobody had confirmed the old one' do
    expect(hidden?(table(1, %w[Itu 50]))).to be(false)
    expect(hidden?(table(2, %w[Itu 60]))).to be(false)
  end

  it 'hides the table a person called out of date, and not the one that came after it' do
    old = table(1, %w[Itu 50])
    CommercialRules::Desk.new(account, nil).reject(account.commercial_rules.last, reason: 'outdated')

    expect(hidden?(old)).to be(true)
    expect(hidden?(table(2, %w[Itu 60]))).to be(false)
  end

  it 'keeps to the confirmed freight until the new table is reviewed' do
    table(1, %w[Itu 50])
    rule = account.commercial_rules.last
    desk = CommercialRules::Desk.new(account, nil)
    desk.confirm(rule)
    desk.publish([rule])

    expect(hidden?(table(2, %w[Itu 60]))).to be(true)
    expect(rule.reload.published.source['gone']).to be(true)
  end
end
