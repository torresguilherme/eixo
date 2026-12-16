require 'rails_helper'

RSpec.describe CrmPipeline::Deals::BoardInsightsService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:first_stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:second_stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }

  def insights_for(deal)
    described_class.new([deal]).perform[deal.id]
  end

  it 'counts the time in stage from the last move into the current stage' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: second_stage, created_at: 20.days.ago)
    create(:deal_stage_change, deal: deal, to_stage_id: second_stage.id, changed_at: 10.days.ago)
    create(:deal_stage_change, deal: deal, to_stage_id: second_stage.id, changed_at: 3.days.ago)
    create(:deal_stage_change, deal: deal, to_stage_id: first_stage.id, changed_at: 1.day.ago)

    expect(insights_for(deal)[:stage_entered_at]).to be_within(2).of(3.days.ago.to_i)
  end

  it 'falls back to the creation date for a deal that never moved' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage, created_at: 5.days.ago)

    expect(insights_for(deal)[:stage_entered_at]).to be_within(2).of(5.days.ago.to_i)
  end

  it 'shows the next open task and how many are open' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)
    create(:crm_task, account: account, deal: deal, title: 'Depois', due_at: 3.days.from_now)
    create(:crm_task, account: account, deal: deal, title: 'Ligar', due_at: 1.day.ago)
    create(:crm_task, account: account, deal: deal, title: 'Feita', due_at: 2.days.ago, completed_at: Time.current)

    expect(insights_for(deal)).to include(next_task_title: 'Ligar', open_tasks_count: 2)
  end

  it 'has no task data for a deal without open tasks' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)

    expect(insights_for(deal)).to include(next_task_title: nil, next_task_due_at: nil, open_tasks_count: 0)
  end

  it 'shows the channel and activity of the most recently active linked conversation' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)
    old_conversation = create(:conversation, account: account, last_activity_at: 3.days.ago)
    recent_conversation = create(:conversation, account: account, last_activity_at: 2.hours.ago)
    create(:deal_conversation, account: account, deal: deal, conversation: old_conversation)
    create(:deal_conversation, account: account, deal: deal, conversation: recent_conversation)

    expect(insights_for(deal)[:last_conversation]).to eq(
      id: recent_conversation.display_id,
      channel_type: recent_conversation.inbox.channel_type,
      last_activity_at: recent_conversation.last_activity_at.to_i
    )
  end

  it 'has no conversation data for a deal without linked conversations' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)

    expect(insights_for(deal)[:last_conversation]).to be_nil
  end
end
