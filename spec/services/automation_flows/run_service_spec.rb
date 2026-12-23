require 'rails_helper'

RSpec.describe AutomationFlows::RunService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 500) }

  before { account.enable_features!('crm_pipeline') }

  def flow_with_steps(steps)
    create(:automation_flow, account: account, event_name: 'deal_created', steps_attributes: steps)
  end

  def action_step(action_name, params)
    { kind: 'action', payload: { 'action_name' => action_name, 'action_params' => params } }
  end

  def if_step(conditions, then_steps, else_steps)
    { kind: 'if', payload: { 'conditions' => conditions, 'then' => then_steps, 'else' => else_steps } }
  end

  describe 'action steps' do
    it 'runs every action step in order against the subject' do
      flow = flow_with_steps([
                               action_step('assign_agent', [nil]),
                               action_step('create_task', ['Follow up'])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(deal.crm_tasks.pluck(:title)).to eq(['Follow up'])
    end

    it 'clears the automatic attribution between steps so a later step is not loop-guarded away' do
      flow = flow_with_steps([action_step('assign_agent', [nil])])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(Current.executed_by).to be_nil
    end
  end

  describe 'wait steps' do
    it 'parks the run and schedules a resume instead of running the next step now' do
      flow = flow_with_steps([
                               action_step('create_task', ['First']),
                               { kind: 'wait', payload: { 'minutes' => 30 } },
                               action_step('create_task', ['Second'])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      expect do
        described_class.new(run: run).perform
      end.to have_enqueued_job(AutomationFlows::ResumeJob)

      expect(run.reload).to be_waiting
      expect(run.next_position).to eq(2)
      # The step after the wait has not run yet.
      expect(deal.crm_tasks.pluck(:title)).to eq(['First'])
    end
  end

  describe 'if steps' do
    let(:condition) do
      { 'attribute_key' => 'value', 'filter_operator' => 'is_greater_than', 'values' => ['1000'] }
    end

    it 'takes the then branch when the condition matches' do
      deal.update!(value: 2000)
      flow = flow_with_steps([
                               if_step([condition],
                                       [action_step('create_task', ['High value'])],
                                       [action_step('create_task', ['Low value'])])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(run.branch_path).to eq([])
      expect(deal.crm_tasks.pluck(:title)).to eq(['High value'])
    end

    it 'takes the else branch when the condition does not match' do
      deal.update!(value: 100)
      flow = flow_with_steps([
                               if_step([condition],
                                       [action_step('create_task', ['High value'])],
                                       [action_step('create_task', ['Low value'])])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(deal.crm_tasks.pluck(:title)).to eq(['Low value'])
    end

    it 'continues with the step after the if when the branch ends' do
      deal.update!(value: 2000)
      flow = flow_with_steps([
                               if_step([condition],
                                       [action_step('create_task', ['High value'])],
                                       []),
                               action_step('create_task', ['Always'])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(deal.crm_tasks.pluck(:title)).to eq(['High value', 'Always'])
    end

    it 'parks on a wait inside a branch and resumes from the branch' do
      deal.update!(value: 2000)
      flow = flow_with_steps([
                               if_step([condition],
                                       [
                                         action_step('create_task', ['High value']),
                                         { kind: 'wait', payload: { 'minutes' => 30 } },
                                         action_step('create_task', ['After branch wait'])
                                       ],
                                       [])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_waiting
      expect(run.branch_path).to eq([{ 'step_position' => 0, 'branch' => 'then' }])
      expect(deal.crm_tasks.pluck(:title)).to eq(['High value'])

      # Resume through the job, which claims and drives the rest of the branch.
      run.update!(resume_at: 1.minute.ago)
      AutomationFlows::ResumeJob.new.perform(run)

      expect(run.reload).to be_completed
      expect(run.branch_path).to eq([])
      expect(deal.crm_tasks.pluck(:title)).to eq(['High value', 'After branch wait'])
    end

    it 'treats a deal-less run as not matching the then branch' do
      flow = flow_with_steps([
                               if_step([condition],
                                       [action_step('create_task', ['High value'])],
                                       [action_step('create_task', ['Fallback'])])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: nil, conversation: nil)

      described_class.new(run: run).perform

      # subject_gone wins because there is no subject at all to act on.
      expect(run.reload).to be_skipped
    end

    it 'runs a flow without if steps exactly as before' do
      flow = flow_with_steps([action_step('create_task', ['Plain'])])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(deal.crm_tasks.pluck(:title)).to eq(['Plain'])
    end
  end

  describe 'branching on a captured value' do
    def variable_if(conditions, then_steps, else_steps)
      { kind: 'if', payload: { 'condition_source' => 'variable', 'conditions' => conditions, 'then' => then_steps, 'else' => else_steps } }
    end

    it 'takes the then branch when the captured variable matches' do
      flow = flow_with_steps([
                               variable_if(
                                 [{ 'attribute_key' => 'orcamento', 'filter_operator' => 'equal_to', 'values' => ['alto'] }],
                                 [action_step('create_task', ['Alto'])],
                                 [action_step('create_task', ['Outro'])]
                               )
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal, variables: { 'orcamento' => 'alto' })

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(deal.crm_tasks.pluck(:title)).to eq(['Alto'])
    end

    it 'takes the else branch when the captured variable does not match' do
      flow = flow_with_steps([
                               variable_if(
                                 [{ 'attribute_key' => 'orcamento', 'filter_operator' => 'equal_to', 'values' => ['alto'] }],
                                 [action_step('create_task', ['Alto'])],
                                 [action_step('create_task', ['Outro'])]
                               )
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal, variables: { 'orcamento' => 'baixo' })

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(deal.crm_tasks.pluck(:title)).to eq(['Outro'])
    end

    it 'routes on a variable without consulting the deal' do
      conversation = create(:conversation, account: account)
      flow = flow_with_steps([
                               variable_if(
                                 [{ 'attribute_key' => 'resposta', 'filter_operator' => 'is_present' }],
                                 [action_step('add_private_note', ['Tem resposta'])],
                                 []
                               )
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: nil, conversation: conversation)
      run.update!(variables: { 'resposta' => 'sim' })

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
    end
  end

  describe 'guards' do
    it 'skips when the flow was deactivated before the run' do
      flow = flow_with_steps([action_step('create_task', ['X'])])
      flow.update!(active: false)
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('flow_inactive')
    end

    it 'skips when the subject is gone' do
      flow = flow_with_steps([action_step('create_task', ['X'])])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: nil, conversation: nil)

      described_class.new(run: run).perform

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('subject_gone')
    end
  end

  describe 'goto and end steps' do
    def labeled_action(label, title)
      { kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => [title], 'label' => label } }
    end

    it 'jumps forward to the step named by the label and skips the steps in between' do
      flow = flow_with_steps([
                               { kind: 'goto', payload: { 'label' => 'skip_target' } },
                               action_step('create_task', ['Skipped']),
                               labeled_action('skip_target', 'Landed')
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(deal.crm_tasks.pluck(:title)).to eq(['Landed'])
    end

    it 'stops a backward jump that loops without a wait or a question' do
      flow = flow_with_steps([
                               labeled_action('loop', 'Tick'),
                               { kind: 'goto', payload: { 'label' => 'loop' } }
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('loop_without_pause')
      # The action ran once; the loop did not repeat it.
      expect(deal.crm_tasks.pluck(:title)).to eq(['Tick'])
    end

    it 'stops a run that reaches the step limit across passes' do
      flow = flow_with_steps([labeled_action('only', 'Tick')])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal,
                                         steps_executed: AutomationFlows::RunLimits::MAX_STEPS)

      described_class.new(run: run).perform

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('too_many_steps')
      expect(deal.crm_tasks.count).to eq(0)
    end

    it 'skips the run when the goto label does not exist' do
      # Saving refuses a broken jump now; a flow saved before that check can still hold one.
      flow = flow_with_steps([{ kind: 'end', payload: {} }])
      flow.steps.first.update!(kind: 'goto', payload: { 'label' => 'missing' })
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('label_not_found')
    end

    it 'ends the run early and does not run the steps after it' do
      flow = flow_with_steps([
                               action_step('create_task', ['Before end']),
                               { kind: 'end', payload: {} },
                               action_step('create_task', ['After end'])
                             ])
      run = create(:automation_flow_run, account: account, automation_flow: flow, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(deal.crm_tasks.pluck(:title)).to eq(['Before end'])
    end
  end
end
