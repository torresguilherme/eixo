require 'rails_helper'

RSpec.describe CrmPipeline::Deals::UpdateService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  def params_for(overrides = {})
    ActionController::Parameters.new(overrides).permit!
  end

  describe '#perform' do
    it 'updates the deal descriptive attributes' do
      described_class.new(deal: deal, params: params_for(name: 'Updated', value: 9000)).perform

      expect(deal.reload.name).to eq('Updated')
      expect(deal.value).to eq(9000)
    end

    it 'assigns and clears the assignee' do
      user = create(:user, account: account)

      described_class.new(deal: deal, params: params_for(assignee_id: user.id)).perform
      expect(deal.reload.assignee).to eq(user)

      described_class.new(deal: deal, params: params_for(assignee_id: nil)).perform
      expect(deal.reload.assignee).to be_nil
    end

    it 'ignores attempts to move the stage through update attributes' do
      other_stage = create(:pipeline_stage, account: account, pipeline: pipeline)

      described_class.new(deal: deal, params: params_for(pipeline_stage_id: other_stage.id)).perform

      expect(deal.reload.pipeline_stage).to eq(stage)
    end

    it 'ignores attempts to change the status through update attributes' do
      described_class.new(deal: deal, params: params_for(status: 'won', lost_reason_id: nil)).perform

      expect(deal.reload.status).to eq('open')
    end

    it 'raises when linking a contact from another account' do
      other_contact = create(:contact)

      expect do
        described_class.new(deal: deal, params: params_for(contact_id: other_contact.id)).perform
      end.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
