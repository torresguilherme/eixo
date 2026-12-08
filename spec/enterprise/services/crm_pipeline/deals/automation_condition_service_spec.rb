require 'rails_helper'

RSpec.describe CrmPipeline::Deals::AutomationConditionService do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) do
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 500, currency: 'BRL', assignee: user)
  end
  let(:rule) { build(:automation_rule, account: account, event_name: 'deal_stage_changed') }

  def condition(attribute_key, filter_operator, values, query_operator = nil)
    { 'attribute_key' => attribute_key, 'filter_operator' => filter_operator, 'values' => values, 'query_operator' => query_operator }
  end

  describe '#perform' do
    it 'matches when the rule has no conditions' do
      rule.conditions = []
      expect(described_class.new(rule: rule, deal: deal).perform).to be(true)
    end

    it 'matches an equal_to condition on the deal value' do
      rule.conditions = [condition('deal_value', 'equal_to', ['500'])]

      expect(described_class.new(rule: rule, deal: deal).perform).to be(true)
    end

    it 'does not match when the value differs' do
      rule.conditions = [condition('deal_value', 'equal_to', ['900'])]

      expect(described_class.new(rule: rule, deal: deal).perform).to be(false)
    end

    it 'supports is_greater_than on numeric attributes' do
      rule.conditions = [condition('deal_value', 'is_greater_than', ['100'])]

      expect(described_class.new(rule: rule, deal: deal).perform).to be(true)
    end

    it 'matches the deal stage, pipeline, currency, assignee and status' do
      rule.conditions = [
        condition('deal_stage_id', 'equal_to', [stage.id.to_s]),
        condition('deal_pipeline_id', 'equal_to', [pipeline.id.to_s], 'and'),
        condition('deal_currency', 'equal_to', ['BRL'], 'and'),
        condition('deal_assignee_id', 'equal_to', [user.id.to_s], 'and'),
        condition('deal_status', 'equal_to', ['open'], 'and')
      ]

      expect(described_class.new(rule: rule, deal: deal).perform).to be(true)
    end

    it 'combines conditions with OR when the query operator is or' do
      rule.conditions = [
        condition('deal_value', 'equal_to', ['900']),
        condition('deal_currency', 'equal_to', ['BRL'], 'or')
      ]

      expect(described_class.new(rule: rule, deal: deal).perform).to be(true)
    end

    it 'does not match when an unsupported attribute is used' do
      rule.conditions = [condition('deal_nonsense', 'equal_to', ['x'])]

      expect(described_class.new(rule: rule, deal: deal).perform).to be(false)
    end
  end
end
