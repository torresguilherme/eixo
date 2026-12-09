require 'rails_helper'

RSpec.describe AutomationFlowStep do
  let(:account) { create(:account) }
  let(:flow) { build(:automation_flow, account: account, event_name: 'deal_created') }

  def if_step(payload)
    described_class.new(automation_flow: flow, kind: 'if', position: 0, payload: payload)
  end

  describe 'validations' do
    it 'rejects an unknown action' do
      step = described_class.new(automation_flow: flow, kind: 'action', position: 0,
                                 payload: { 'action_name' => 'explode' })
      expect(step).not_to be_valid
    end

    it 'rejects an unsupported action' do
      step = described_class.new(automation_flow: flow, kind: 'action', position: 0,
                                 payload: { 'action_name' => 'send_attachment' })
      expect(step).not_to be_valid
    end

    it 'accepts a supported action' do
      step = described_class.new(automation_flow: flow, kind: 'action', position: 0,
                                 payload: { 'action_name' => 'create_task', 'action_params' => ['X'] })
      expect(step).to be_valid
    end

    it 'rejects a wait outside the allowed range' do
      step = described_class.new(automation_flow: flow, kind: 'wait', position: 0,
                                 payload: { 'minutes' => 1 })
      expect(step).not_to be_valid
    end

    it 'accepts a wait inside the allowed range' do
      step = described_class.new(automation_flow: flow, kind: 'wait', position: 0,
                                 payload: { 'minutes' => 60 })
      expect(step).to be_valid
    end

    it 'rejects an unknown kind' do
      step = described_class.new(automation_flow: flow, kind: 'jump', position: 0, payload: {})
      expect(step).not_to be_valid
    end
  end

  describe 'goto and end steps' do
    def step_for(kind, payload)
      described_class.new(automation_flow: flow, kind: kind, position: 0, payload: payload)
    end

    it 'accepts a goto with a label' do
      expect(step_for('goto', { 'label' => 'retry' })).to be_valid
    end

    it 'rejects a goto without a label' do
      step = step_for('goto', {})
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('goto requires a label')
    end

    it 'accepts an end step with no payload' do
      expect(step_for('end', {})).to be_valid
    end

    it 'rejects an end step carrying a payload' do
      step = step_for('end', { 'minutes' => 5 })
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('end takes no payload')
    end

    it 'accepts a survey step with no payload' do
      expect(step_for('survey', {})).to be_valid
    end

    it 'accepts a survey step carrying only its name' do
      expect(step_for('survey', { 'label' => 'feedback' })).to be_valid
    end

    it 'rejects a survey step carrying any other payload' do
      step = step_for('survey', { 'content' => 'How are we doing?' })
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('survey takes no payload')
    end

    it 'accepts a label on a top-level step' do
      step = step_for('message', { 'content' => 'Hi', 'content_type' => 'text', 'label' => 'welcome' })
      expect(step).to be_valid
    end

    it 'rejects a label longer than the limit' do
      step = step_for('message', { 'content' => 'Hi', 'content_type' => 'text',
                                   'label' => 'a' * (described_class::LABEL_MAX_LENGTH + 1) })
      expect(step).not_to be_valid
    end

    it 'rejects a duplicate label among the flow steps' do
      account.enable_features!('crm_pipeline')
      saved_flow = create(:automation_flow, account: account, event_name: 'deal_created')
      saved_flow.ordered_steps = [
        { kind: 'message', payload: { 'content' => 'Hi', 'content_type' => 'text', 'label' => 'welcome' } },
        { kind: 'message', payload: { 'content' => 'Again', 'content_type' => 'text', 'label' => 'welcome' } }
      ]

      expect(saved_flow).not_to be_valid
    end
  end

  describe 'message and ask steps' do
    def step_for(kind, payload)
      described_class.new(automation_flow: flow, kind: kind, position: 0, payload: payload)
    end

    it 'accepts a text message' do
      expect(step_for('message', { 'content' => 'Hi', 'content_type' => 'text' })).to be_valid
    end

    it 'accepts an interactive message with items' do
      step = step_for('message', { 'content' => 'Pick', 'content_type' => 'input_select',
                                   'items' => [{ 'title' => 'A', 'value' => 'a' }] })
      expect(step).to be_valid
    end

    it 'rejects a message without content' do
      step = step_for('message', { 'content' => '  ', 'content_type' => 'text' })
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('content is required')
    end

    it 'rejects an interactive message without items' do
      step = step_for('message', { 'content' => 'Pick', 'content_type' => 'input_select', 'items' => [] })
      expect(step).not_to be_valid
    end

    it 'rejects an unsupported content type' do
      step = step_for('message', { 'content' => 'Hi', 'content_type' => 'form' })
      expect(step).not_to be_valid
    end

    it 'accepts a link button with an http(s) uri' do
      step = step_for('message', { 'content' => 'Pick', 'content_type' => 'input_select',
                                   'items' => [{ 'title' => 'Site', 'value' => 'site', 'uri' => 'https://example.com' }] })
      expect(step).to be_valid
    end

    it 'rejects a link button whose uri is not http(s)' do
      step = step_for('message', { 'content' => 'Pick', 'content_type' => 'input_select',
                                   'items' => [{ 'title' => 'Site', 'value' => 'site', 'uri' => 'ftp://example.com' }] })
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('button link must be an http(s) url')
    end

    it 'accepts an ask with a contact target' do
      step = step_for('ask', { 'content' => 'Name?', 'content_type' => 'text',
                               'target' => { 'scope' => 'contact', 'key' => 'nickname' } })
      expect(step).to be_valid
    end

    it 'accepts an ask with a variable target' do
      step = step_for('ask', { 'content' => 'Name?', 'content_type' => 'text',
                               'target' => { 'scope' => 'variable', 'name' => 'name' } })
      expect(step).to be_valid
    end

    it 'rejects an ask without a target' do
      step = step_for('ask', { 'content' => 'Name?', 'content_type' => 'text' })
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('ask requires a target scope')
    end

    it 'rejects an ask with an unsupported target scope' do
      step = step_for('ask', { 'content' => 'Name?', 'content_type' => 'text',
                               'target' => { 'scope' => 'inbox', 'key' => 'x' } })
      expect(step).not_to be_valid
    end
  end

  describe 'if step' do
    let(:condition) do
      { 'attribute_key' => 'deal_value', 'filter_operator' => 'is_greater_than', 'values' => ['1000'] }
    end

    it 'requires conditions' do
      step = if_step({ 'conditions' => [], 'then' => [], 'else' => [] })
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('if requires conditions')
    end

    it 'rejects an unsupported condition attribute' do
      step = if_step({ 'conditions' => [{ 'attribute_key' => 'nonsense', 'filter_operator' => 'equal_to', 'values' => ['1'] }] })
      expect(step).not_to be_valid
    end

    it 'accepts supported conditions and action steps in both branches' do
      step = if_step(
        {
          'conditions' => [condition],
          'then' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'create_task', 'action_params' => ['T'] } }],
          'else' => [{ 'kind' => 'wait', 'payload' => { 'minutes' => 60 } }]
        }
      )
      expect(step).to be_valid
    end

    it 'rejects an unsupported action inside a branch' do
      step = if_step(
        {
          'conditions' => [condition],
          'then' => [{ 'kind' => 'action', 'payload' => { 'action_name' => 'send_attachment' } }]
        }
      )
      expect(step).not_to be_valid
    end

    it 'rejects a nested if inside a branch' do
      step = if_step(
        {
          'conditions' => [condition],
          'then' => [{ 'kind' => 'if', 'payload' => { 'conditions' => [condition] } }]
        }
      )
      expect(step).not_to be_valid
    end

    it 'accepts a branch on a captured variable' do
      step = if_step(
        {
          'condition_source' => 'variable',
          'conditions' => [{ 'attribute_key' => 'orcamento', 'filter_operator' => 'equal_to', 'values' => ['alto'] }],
          'then' => [],
          'else' => []
        }
      )
      expect(step).to be_valid
    end

    it 'rejects an unknown condition source' do
      step = if_step(
        {
          'condition_source' => 'contact',
          'conditions' => [condition],
          'then' => [],
          'else' => []
        }
      )
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('if condition_source contact is not supported')
    end

    it 'rejects a variable name that is not a valid identifier' do
      step = if_step(
        {
          'condition_source' => 'variable',
          'conditions' => [{ 'attribute_key' => 'has space', 'filter_operator' => 'equal_to', 'values' => ['x'] }],
          'then' => [],
          'else' => []
        }
      )
      expect(step).not_to be_valid
      expect(step.errors[:payload]).to include('if has an unsupported variable name')
    end
  end

  describe '.normalize_steps' do
    it 'reduces nested branch steps to their kind and payload' do
      steps = [
        {
          kind: 'if',
          payload: {
            conditions: [{ attribute_key: 'deal_value', filter_operator: 'is_greater_than', values: ['1000'] }],
            then: [{ kind: 'action', payload: { action_name: 'create_task', action_params: ['T'] }, extra: 'drop' }],
            else: []
          }
        }
      ]

      normalized = described_class.normalize_steps(steps)

      expect(normalized.first[:kind]).to eq('if')
      expected_step = { 'kind' => 'action', 'payload' => { 'action_name' => 'create_task', 'action_params' => ['T'] } }
      expect(normalized.first[:payload]['then'].first).to eq(expected_step)
      expect(normalized.first[:payload]['else']).to eq([])
    end

    it 'keeps ordinary action and wait steps unchanged' do
      steps = [{ kind: 'action', payload: { action_name: 'create_task', action_params: ['T'] } }]
      normalized = described_class.normalize_steps(steps)
      expect(normalized.first[:payload]['action_name']).to eq('create_task')
    end
  end
end
