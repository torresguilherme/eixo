require 'rails_helper'

RSpec.describe AiAgents::Capabilities do
  let(:agent) { create(:ai_agent, use_catalog: false) }

  it 'follows what the company turned on' do
    agent.channels.each { |channel| channel.update!(mode: 'suggest') }
    expect(described_class.new(agent.reload).as_json).to include(can: include('suggest', 'calculate'), off: %w[catalog send])

    agent.update!(use_catalog: true)
    agent.channels.each { |channel| channel.update!(mode: 'auto') }
    expect(described_class.new(agent.reload).as_json).to include(can: include('catalog', 'send'), off: %w[suggest])
  end

  # The day the model gets a new field, someone has to say here whether it is an action.
  it 'describes an answer format that has no action in it' do
    fields = AiAgents::Commerce::Contract.schema(AiAgents::ResponseParser::SCHEMA)[:properties].keys
    expect(fields).to match_array(%i[reply handoff handoff_reason no_reply knowledge_gap intent summary introduces_self asks facts claims
                                     calculations consult])
    expect(AiAgents::Commerce::Contract::TOOLS).to match_array(%w[product price stock conditions freight knowledge])
  end
end
