require 'rails_helper'

RSpec.describe AiAgents::ContactMemoryEditor do
  let(:account) { create(:account) }
  let(:admin) { create(:user, :administrator, account: account) }
  let(:contact) { create(:contact, account: account, name: 'Nome Original') }
  let(:conversation) { create(:conversation, account: account, contact: contact) }
  let(:editor) { described_class.new(contact, actor: admin) }

  it 'differentiates a correction from explicit confirmation and keeps provenance' do
    editor.apply('name', action: 'correct', value: 'Nome Certo')
    editor.apply('name', action: 'confirm')

    fact = AiContactMemory.find_by!(contact: contact).facts['name']
    expect(fact).to include('source' => 'operator', 'status' => 'confirmed', 'value' => 'Nome Certo')
    expect(fact['previous'].first).to include('status' => 'unconfirmed', 'value' => 'Nome Certo')
  end

  it 'suppresses profile fallback, clears derived state and prevents an old context from committing' do
    editor.apply('name', action: 'confirm', value: 'Nome Original')
    state = AiConversationState.for(conversation)
    state.store!('summary' => 'Nome Original', 'facts' => { 'need' => { 'value' => 'Nome Original' } })
    earlier = AiAgents::ConversationMemory.new(conversation)
    expect(earlier.facts.value('name')).to eq('Nome Original')

    travel 1.second do
      editor.apply('name', action: 'forget')
      earlier.with_current { |_current, unchanged| expect(unchanged).to be(false) }
    end

    later = AiAgents::ConversationMemory.new(conversation)
    expect(later.facts.facts['name']).to include('status' => 'erased')
    expect(later.facts.value('name')).to be_nil
    expect(later.profile[:name]).to be_nil
    expect(later.state.summary).to be_nil
    expect(AiContactMemory.find_by!(contact: contact).facts.to_json).not_to include('Nome Original')
  end

  it 'shares facts between conversations for the same id, never between identical names' do
    editor.apply('name', action: 'confirm', value: 'Só este contato')
    other_channel = create(:conversation, account: account, contact: contact)
    same_name = create(:contact, account: account, name: 'Nome Original')
    unrelated = create(:conversation, account: account, contact: same_name)

    expect(AiAgents::ConversationMemory.new(other_channel).facts.value('name')).to eq('Só este contato')
    expect(AiAgents::ConversationMemory.new(unrelated).facts.value('name')).to be_nil
  end

  it 'preserves suppression when the CRM explicitly merges independently learned identities' do
    duplicate = create(:contact, account: account, name: 'Nome Original')
    described_class.new(duplicate, actor: admin).apply('name', action: 'confirm', value: 'Nome Original')
    editor.apply('name', action: 'forget')

    ContactMergeAction.new(account: account, base_contact: contact, mergee_contact: duplicate).perform

    merged = AiContactMemory.find_by!(contact: contact)
    expect(merged.facts['name']).to include('status' => 'erased')
    expect(merged.facts.to_json).not_to include('Nome Original')
  end
end
