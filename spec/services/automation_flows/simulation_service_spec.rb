require 'rails_helper'

RSpec.describe AutomationFlows::SimulationService do
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account, value: 5000) }

  before { account.enable_features!('crm_pipeline') }

  def flow_with_steps(steps)
    create(:automation_flow, account: account, steps_attributes: steps)
  end

  def simulate(flow, deal: nil)
    described_class.new(automation_flow: flow, deal: deal).perform
  end

  describe 'a linear flow' do
    it 'walks every step and reports it as simulated' do
      flow = flow_with_steps([
                               { kind: 'message', payload: { 'content' => 'Hi', 'content_type' => 'text' } },
                               { kind: 'action', payload: { 'action_name' => 'add_label', 'action_params' => ['vip'] } }
                             ])

      result = simulate(flow)

      expect(result[:status]).to eq('completed')
      expect(result[:trace].pluck(:outcome)).to eq(%w[simulated simulated])
      expect(result[:trace].pluck(:kind)).to eq(%w[message action])
    end

    it 'performs no side effects: no run is persisted' do
      flow = flow_with_steps([{ kind: 'message', payload: { 'content' => 'Hi', 'content_type' => 'text' } }])

      expect { simulate(flow) }.not_to(change { account.automation_flow_runs.count })
    end
  end

  describe 'a wait step' do
    it 'reports the pause and stops the walk there' do
      flow = flow_with_steps([
                               { kind: 'wait', payload: { 'minutes' => 60 } },
                               { kind: 'message', payload: { 'content' => 'Later', 'content_type' => 'text' } }
                             ])

      result = simulate(flow)

      expect(result[:status]).to eq('waiting')
      expect(result[:trace].pluck(:outcome)).to eq(%w[waiting])
    end
  end

  describe 'an ask step' do
    it 'reports that it would wait for an answer' do
      flow = flow_with_steps([
                               { kind: 'ask', payload: { 'content' => 'Name?', 'content_type' => 'text',
                                                         'target' => { 'scope' => 'variable', 'name' => 'name' } } }
                             ])

      expect(simulate(flow)[:status]).to eq('awaiting_answer')
    end
  end

  describe 'an end step' do
    it 'finishes the walk early without reading later steps' do
      flow = flow_with_steps([
                               { kind: 'end', payload: {} },
                               { kind: 'message', payload: { 'content' => 'Never', 'content_type' => 'text' } }
                             ])

      result = simulate(flow)

      expect(result[:status]).to eq('ended')
      expect(result[:trace].length).to eq(1)
    end
  end

  describe 'a goto step' do
    it 'jumps to the labelled step' do
      flow = flow_with_steps([
                               { kind: 'goto', payload: { 'label' => 'target' } },
                               { kind: 'message', payload: { 'content' => 'Skipped', 'content_type' => 'text' } },
                               { kind: 'message', payload: { 'content' => 'Landed', 'content_type' => 'text', 'label' => 'target' } }
                             ])

      result = simulate(flow)

      expect(result[:status]).to eq('completed')
      expect(result[:trace].pluck(:outcome)).to eq(%w[jumped simulated])
    end

    it 'reports a dead end when the label names no step' do
      # Saving refuses a broken jump now; a flow saved before that check can still hold one.
      flow = flow_with_steps([{ kind: 'end', payload: {} }])
      flow.steps.first.update!(kind: 'goto', payload: { 'label' => 'missing' })

      expect(simulate(flow)[:status]).to eq('label_not_found')
    end

    it 'reports a loop back with no wait or question, like the runtime' do
      flow = flow_with_steps([
                               { kind: 'message', payload: { 'content' => 'Hi', 'content_type' => 'text', 'label' => 'again' } },
                               { kind: 'goto', payload: { 'label' => 'again' } }
                             ])

      result = simulate(flow)

      expect(result[:status]).to eq('loop_without_pause')
      expect(result[:trace].pluck(:outcome)).to eq(%w[simulated loop_without_pause])
    end

    it 'allows a loop back that passes through a wait' do
      flow = flow_with_steps([
                               { kind: 'wait', payload: { 'minutes' => 10, 'label' => 'again' } },
                               { kind: 'goto', payload: { 'label' => 'again' } }
                             ])

      expect(simulate(flow)[:status]).to eq('waiting')
    end
  end

  describe 'an if step' do
    it 'takes the then branch when the deal matches the conditions' do
      flow = flow_with_steps([
                               { kind: 'if', payload: {
                                 'conditions' => [{ 'attribute_key' => 'value', 'filter_operator' => 'is_greater_than', 'values' => 1000 }],
                                 'then' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'add_label', 'action_params' => ['big'] } }],
                                 'else' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'add_label', 'action_params' => ['small'] } }]
                               } }
                             ])

      result = simulate(flow, deal: deal)

      expect(result[:status]).to eq('completed')
      expect(result[:trace].pluck(:outcome)).to eq(['branch:then', 'simulated'])
    end

    it 'takes the else branch when the deal does not match' do
      small = create(:deal, account: account, value: 10)
      flow = flow_with_steps([
                               { kind: 'if', payload: {
                                 'conditions' => [{ 'attribute_key' => 'value', 'filter_operator' => 'is_greater_than', 'values' => 1000 }],
                                 'then' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'add_label', 'action_params' => ['big'] } }],
                                 'else' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'add_label', 'action_params' => ['small'] } }]
                               } }
                             ])

      result = simulate(flow, deal: small)

      expect(result[:trace].pluck(:outcome)).to eq(['branch:else', 'simulated'])
    end

    it 'defaults to the else branch when no deal is given' do
      flow = flow_with_steps([
                               { kind: 'if', payload: {
                                 'conditions' => [{ 'attribute_key' => 'value', 'filter_operator' => 'is_present', 'values' => '' }],
                                 'then' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'add_label', 'action_params' => ['big'] } }],
                                 'else' => []
                               } }
                             ])

      expect(simulate(flow)[:trace].pluck(:outcome)).to eq(['branch:else'])
    end

    it 'continues with the step after the if once the branch ends' do
      flow = flow_with_steps([
                               { kind: 'if', payload: {
                                 'conditions' => [{ 'attribute_key' => 'value', 'filter_operator' => 'is_present', 'values' => '' }],
                                 'then' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'add_label', 'action_params' => ['big'] } }],
                                 'else' => []
                               } },
                               { kind: 'message', payload: { 'content' => 'After', 'content_type' => 'text' } }
                             ])

      result = simulate(flow, deal: deal)

      expect(result[:trace].pluck(:outcome)).to eq(['branch:then', 'simulated', 'simulated'])
    end
  end
end
