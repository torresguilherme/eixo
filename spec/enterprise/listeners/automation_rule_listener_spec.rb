require 'rails_helper'

describe AutomationRuleListener do
  let(:listener) { described_class.instance }
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }
  let(:action_service) { double }
  let(:condition_service) { double }

  before do
    account.enable_features!('crm_pipeline', 'delayed_automations')
    allow(CrmPipeline::Deals::AutomationActionService).to receive(:new).and_return(action_service)
    allow(action_service).to receive(:perform)
    allow(CrmPipeline::Deals::AutomationConditionService).to receive(:new).and_return(condition_service)
    allow(condition_service).to receive(:perform).and_return(true)
  end

  def event_for(event_name)
    Events::Base.new(event_name, Time.zone.now, { deal: deal, performed_by: nil })
  end

  describe 'deal_created' do
    let!(:automation_rule) { create(:automation_rule, event_name: 'deal_created', account: account) }

    it 'runs matching rules against the deal' do
      listener.deal_created(event_for('deal.created'))

      expect(CrmPipeline::Deals::AutomationActionService).to have_received(:new).with(rule: automation_rule, account: account, deal: deal)
    end

    it 'does not run rules when the change was performed by an automation' do
      event = event_for('deal.created')
      event.data[:performed_by] = automation_rule

      listener.deal_created(event)

      expect(CrmPipeline::Deals::AutomationActionService).not_to have_received(:new)
    end

    it 'does not run rules for another account' do
      other_account = create(:account)
      other_account.enable_features!('crm_pipeline')
      other_deal = create(:deal, account: other_account)

      listener.deal_created(Events::Base.new('deal.created', Time.zone.now, { deal: other_deal, performed_by: nil }))

      expect(CrmPipeline::Deals::AutomationActionService).not_to have_received(:new)
    end
  end

  describe 'delayed deal rules' do
    let(:automation_rule) do
      create(:automation_rule, event_name: 'deal_stage_changed', account: account, execution_delay: 60)
    end

    before { automation_rule }

    it 'arms a pending execution instead of acting immediately when delayed automations is on' do
      expect do
        listener.deal_stage_changed(event_for('deal.stage_changed'))
      end.to change(DealAutomationPendingExecution, :count).by(1)

      expect(CrmPipeline::Deals::AutomationActionService).not_to have_received(:new)
    end

    it 'does nothing when delayed automations is off' do
      account.disable_features!('delayed_automations')

      expect do
        listener.deal_stage_changed(event_for('deal.stage_changed'))
      end.not_to change(DealAutomationPendingExecution, :count)
    end
  end

  describe 'deal_stage_changed' do
    let!(:automation_rule) { create(:automation_rule, event_name: 'deal_stage_changed', account: account) }

    it 'runs matching rules against the deal' do
      listener.deal_stage_changed(event_for('deal.stage_changed'))

      expect(CrmPipeline::Deals::AutomationActionService).to have_received(:new).with(rule: automation_rule, account: account, deal: deal)
    end
  end

  describe 'deal_closed' do
    let!(:automation_rule) { create(:automation_rule, event_name: 'deal_closed', account: account) }

    it 'runs matching rules against the deal' do
      listener.deal_closed(event_for('deal.closed'))

      expect(CrmPipeline::Deals::AutomationActionService).to have_received(:new).with(rule: automation_rule, account: account, deal: deal)
    end
  end

  describe 'lead scoring' do
    it 'enqueues a scoring job on deal creation, stage change and close' do
      expect { listener.deal_created(event_for('deal.created')) }
        .to have_enqueued_job(CrmPipeline::Deals::LeadScoringJob).with(deal.id)
      expect { listener.deal_stage_changed(event_for('deal.stage_changed')) }
        .to have_enqueued_job(CrmPipeline::Deals::LeadScoringJob).with(deal.id)
      expect { listener.deal_closed(event_for('deal.closed')) }
        .to have_enqueued_job(CrmPipeline::Deals::LeadScoringJob).with(deal.id)
    end

    it 'enqueues a scoring job when the deal value or close date changes' do
      expect { listener.deal_updated(event_for('deal.updated')) }
        .to have_enqueued_job(CrmPipeline::Deals::LeadScoringJob).with(deal.id)
    end

    it 'does not enqueue scoring when the CRM pipeline feature is off' do
      account.disable_features!('crm_pipeline')

      expect { listener.deal_updated(event_for('deal.updated')) }
        .not_to have_enqueued_job(CrmPipeline::Deals::LeadScoringJob)
    end
  end
end
