require 'rails_helper'

RSpec.describe AutomationRules::TriggerPendingExecutionsJob do
  let(:account) { create(:account).tap { |account| account.enable_features!('crm_pipeline', 'delayed_automations') } }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }
  let(:rule) { create(:automation_rule, account: account, event_name: 'deal_stage_changed', execution_delay: 60, conditions: []) }

  it 'enqueues a processor for a due deal row' do
    row = create(:deal_automation_pending_execution, account: account, deal: deal, automation_rule: rule, due_at: 1.minute.ago)

    expect { described_class.perform_now }
      .to have_enqueued_job(AutomationRules::ProcessDealPendingExecutionJob).with(row)
  end

  it 'does not enqueue a row that is not due yet' do
    create(:deal_automation_pending_execution, account: account, deal: deal, automation_rule: rule, due_at: 1.hour.from_now)

    expect { described_class.perform_now }
      .not_to have_enqueued_job(AutomationRules::ProcessDealPendingExecutionJob)
  end

  it 'purges terminal rows beyond retention' do
    old = create(:deal_automation_pending_execution, account: account, deal: deal, automation_rule: rule,
                                                     status: 'executed', updated_at: 40.days.ago)

    described_class.perform_now

    expect(DealAutomationPendingExecution.exists?(old.id)).to be(false)
  end

  describe 'salesbot flow runs' do
    let(:flow) { create(:automation_flow, account: account, event_name: 'deal_created', steps_attributes: []) }

    it 'enqueues a resume for a flow run whose wait has elapsed' do
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal,
                                         status: 'waiting', resume_at: 1.minute.ago, next_position: 1)

      expect { described_class.perform_now }
        .to have_enqueued_job(AutomationFlows::ResumeJob).with(run)
    end

    it 'does not enqueue a flow run that is still waiting' do
      create(:automation_flow_run, account: account, automation_flow: flow, deal: deal,
                                   status: 'waiting', resume_at: 1.hour.from_now, next_position: 1)

      expect { described_class.perform_now }
        .not_to have_enqueued_job(AutomationFlows::ResumeJob)
    end

    it 'skips flow runs of accounts whose feature was disabled after the run started' do
      paused = create(:account).tap { |a| a.enable_features!('crm_pipeline') }
      paused_pipeline = create(:pipeline, account: paused)
      paused_deal = create(:deal, account: paused, pipeline: paused_pipeline,
                                  pipeline_stage: create(:pipeline_stage, account: paused, pipeline: paused_pipeline))
      paused_flow = create(:automation_flow, account: paused, event_name: 'deal_created', steps_attributes: [])
      create(:automation_flow_run, account: paused, automation_flow: paused_flow, deal: paused_deal,
                                   status: 'waiting', resume_at: 1.minute.ago, next_position: 1)
      paused.disable_features!('crm_pipeline')

      expect { described_class.perform_now }
        .not_to have_enqueued_job(AutomationFlows::ResumeJob)
    end

    it 'purges terminal flow runs beyond retention' do
      old = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal,
                                         status: 'completed', updated_at: 40.days.ago)

      described_class.perform_now

      expect(AutomationFlowRun.exists?(old.id)).to be(false)
    end
  end
end
