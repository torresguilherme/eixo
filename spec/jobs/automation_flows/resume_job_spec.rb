require 'rails_helper'

RSpec.describe AutomationFlows::ResumeJob do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  before { account.enable_features!('crm_pipeline') }

  def run_with(steps)
    flow = create(:automation_flow, account: account, event_name: 'deal_created', steps_attributes: steps)
    create(:automation_flow_run, account: account, automation_flow: flow, deal: deal,
                                 status: 'waiting', resume_at: 1.minute.ago, next_position: 1)
  end

  it 'resumes a due run and completes the remaining steps' do
    run = run_with([
                     { kind: 'wait', payload: { 'minutes' => 30 } },
                     { kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['After wait'] } }
                   ])

    described_class.new.perform(run)

    expect(run.reload).to be_completed
    expect(deal.crm_tasks.pluck(:title)).to eq(['After wait'])
  end

  it 'skips a run that waited past the resume window' do
    run = run_with([{ kind: 'wait', payload: { 'minutes' => 30 } }])
    run.update!(resume_at: 4.days.ago)

    described_class.new.perform(run)

    expect(run.reload).to be_skipped
    expect(run.skip_reason).to eq('expired')
  end

  it 'skips when the flow was deactivated while waiting' do
    run = run_with([{ kind: 'wait', payload: { 'minutes' => 30 } }])
    run.automation_flow.update!(active: false)

    described_class.new.perform(run)

    expect(run.reload).to be_skipped
    expect(run.skip_reason).to eq('flow_inactive')
  end

  it 'resumes a due run exactly once when performed twice' do
    run = run_with([
                     { kind: 'wait', payload: { 'minutes' => 30 } },
                     { kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['Once'] } }
                   ])

    described_class.new.perform(run)
    described_class.new.perform(run)

    expect(deal.crm_tasks.pluck(:title)).to eq(['Once'])
    expect(run.reload).to be_completed
  end

  it 'does nothing when the run is not waiting' do
    run = run_with([{ kind: 'wait', payload: { 'minutes' => 30 } }])
    run.update!(status: 'completed', resume_at: nil)

    described_class.new.perform(run)

    expect(run.reload).to be_completed
  end

  it 'skips a run whose ask timed out unanswered instead of resuming into the next step' do
    flow = create(:automation_flow, account: account, event_name: 'deal_created',
                                    steps_attributes: [
                                      { kind: 'ask', payload: { 'content' => 'Q', 'content_type' => 'text',
                                                                'target' => { 'scope' => 'variable', 'name' => 'n' } } },
                                      { kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['After ask'] } }
                                    ])
    run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal,
                                       status: 'waiting', resume_at: 1.minute.ago, next_position: 1, awaiting_message_id: 999)

    described_class.new.perform(run)

    expect(run.reload).to be_skipped
    expect(run.skip_reason).to eq('reply_timeout')
    expect(deal.crm_tasks.pluck(:title)).to eq([])
  end
end
