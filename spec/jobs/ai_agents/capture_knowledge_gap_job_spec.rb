require 'rails_helper'

RSpec.describe AiAgents::CaptureKnowledgeGapJob do
  let(:account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account) }
  let(:conversation) { create(:conversation, account: account) }

  def capture(question)
    message = create(:message, account: account, conversation: conversation, content: question, message_type: :incoming)
    run = AiAgentRun.create!(account: account, ai_agent: agent, conversation: conversation, trigger_message_id: message.id,
                             status: 'handed_off', evidence: { 'gap_reason' => 'unknown_attribute' })
    described_class.perform_now(run.id)
    described_class.perform_now(run.id)
    run.reload.ai_knowledge_gap_id
  end

  it 'groups normalized matching questions without duplicating retries or mixing products' do
    chocolate = capture('Qual é o tamanho do bolo de chocolate?')
    same = capture('Qual e o tamanho do bolo de CHOCOLATE!')
    vanilla = capture('Qual é o tamanho do bolo de baunilha?')

    expect(same).to eq(chocolate)
    expect(vanilla).not_to eq(chocolate)
    expect(AiKnowledgeGap.find(chocolate).occurrences).to eq(2)
    expect(AiKnowledgeGap.find(chocolate).attributes.values).not_to include('Qual é o tamanho do bolo de chocolate?')
  end
end
