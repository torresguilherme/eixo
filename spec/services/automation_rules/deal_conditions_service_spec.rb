require 'rails_helper'

RSpec.describe AutomationRules::DealConditionsService do
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account, value: 1500, source: 'Instagram') }

  def matches?(*conditions)
    rule = build(:automation_rule, account: account, conditions: conditions)
    described_class.new(rule, deal).perform
  end

  def condition(key, operator, values, query_operator = nil)
    { 'attribute_key' => key, 'filter_operator' => operator, 'values' => Array(values), 'query_operator' => query_operator }
  end

  it 'matches every deal when there are no conditions' do
    expect(matches?).to be(true)
  end

  it 'compares ids as strings, as the dashboard sends them' do
    expect(matches?(condition('pipeline_stage_id', 'equal_to', deal.pipeline_stage_id.to_s))).to be(true)
    expect(matches?(condition('pipeline_id', 'not_equal_to', deal.pipeline_id))).to be(false)
  end

  it 'compares the value numerically' do
    expect(matches?(condition('value', 'is_greater_than', '1000'))).to be(true)
    expect(matches?(condition('value', 'is_less_than', '1000'))).to be(false)
  end

  it 'matches text in the source' do
    expect(matches?(condition('source', 'contains', 'insta'))).to be(true)
  end

  it 'combines conditions left to right with and/or' do
    expect(matches?(condition('value', 'is_greater_than', '5000', 'or'), condition('source', 'contains', 'insta'))).to be(true)
    expect(matches?(condition('value', 'is_greater_than', '5000', 'and'), condition('source', 'contains', 'insta'))).to be(false)
  end

  it 'compares the value as a number for equal and not equal' do
    expect(matches?(condition('value', 'equal_to', '1500'))).to be(true)
    expect(matches?(condition('value', 'equal_to', ['900', '1500.00']))).to be(true)
    expect(matches?(condition('value', 'not_equal_to', '1500'))).to be(false)
    expect(matches?(condition('value', 'equal_to', 'abc'))).to be(false)
  end

  it 'reads the stage from the snapshot of the event when one is given' do
    rule = build(:automation_rule, account: account,
                                   conditions: [condition('pipeline_stage_id', 'equal_to', '999')])

    expect(described_class.new(rule, deal).perform).to be(false)
    expect(described_class.new(rule, deal, snapshot: { 'pipeline_stage_id' => 999 }).perform).to be(true)
  end

  it 'never matches an unknown operator or a non-numeric comparison' do
    expect(matches?(condition('source', 'is_greater_than', '1'))).to be(false)
    expect(matches?(condition('value', 'starts_with', '1'))).to be(false)
  end
end
