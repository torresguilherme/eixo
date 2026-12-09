require 'rails_helper'

RSpec.describe AutomationFlows::VariableConditionService do
  let(:account) { create(:account) }
  let(:flow) { create(:automation_flow, account: account, event_name: 'conversation_created') }

  def run_with(variables)
    create(:automation_flow_run, account: account, automation_flow: flow, variables: variables)
  end

  def condition(attribute_key, filter_operator, values = [])
    { 'attribute_key' => attribute_key, 'filter_operator' => filter_operator, 'values' => values }
  end

  it 'matches when the captured value equals the rule value' do
    service = described_class.new(run: run_with('orcamento' => 'alto'))

    expect(service.perform([condition('orcamento', 'equal_to', ['alto'])])).to be(true)
    expect(service.perform([condition('orcamento', 'equal_to', ['baixo'])])).to be(false)
  end

  it 'treats an uncaptured variable as blank, so presence can route the empty path' do
    service = described_class.new(run: run_with({}))

    expect(service.perform([condition('answer', 'is_present')])).to be(false)
    expect(service.perform([condition('answer', 'is_not_present')])).to be(true)
  end

  it 'compares two numeric strings numerically' do
    service = described_class.new(run: run_with('orcamento' => '1200'))

    expect(service.perform([condition('orcamento', 'is_greater_than', ['1000'])])).to be(true)
    expect(service.perform([condition('orcamento', 'is_less_than', ['1000'])])).to be(false)
  end

  it 'matches a substring with contains' do
    service = described_class.new(run: run_with('resposta' => 'Quero o plano anual'))

    expect(service.perform([condition('resposta', 'contains', ['anual'])])).to be(true)
    expect(service.perform([condition('resposta', 'does_not_contain', ['mensal'])])).to be(true)
  end

  it 'combines conditions with their own query operator' do
    run = run_with('a' => '1', 'b' => '2')
    service = described_class.new(run: run)
    both = [condition('a', 'equal_to', ['1']), condition('b', 'equal_to', ['x']).merge('query_operator' => 'or')]

    expect(service.perform(both)).to be(true)
  end

  it 'treats an empty condition list as matching' do
    expect(described_class.new(run: run_with({})).perform([])).to be(true)
  end

  it 'scores a dry run without a run as not matching' do
    service = described_class.new(run: nil)

    expect(service.perform([condition('x', 'equal_to', ['1'])])).to be(false)
    expect(service.perform([condition('x', 'is_not_present')])).to be(true)
  end
end
