require 'rails_helper'

RSpec.describe CrmPipeline::Deals::FollowMoneyService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let!(:new_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, position: 0) }
  let!(:awaiting_payment) { create(:pipeline_stage, account: account, pipeline: pipeline, position: 1) }
  let!(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, position: 2, stage_type: 'won') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: new_stage) }

  before { account.enable_features!('crm_pipeline') }

  it 'moves the deal to the last open stage when a proposal is accepted' do
    described_class.new(deal: deal, event: :proposal_accepted).perform

    expect(deal.reload.pipeline_stage).to eq(awaiting_payment)
    expect(deal.deal_stage_changes.last.note).to be_present
  end

  it 'does not move a deal that is already at the closing stage' do
    deal.update!(pipeline_stage: awaiting_payment)

    expect { described_class.new(deal: deal, event: :proposal_accepted).perform }
      .not_to change(DealStageChange, :count)
  end

  it 'keeps a deposit open and wins the deal after the remaining Pix is paid' do
    deposit = create(:pix_charge, account: account, deal: deal, amount: 250)
    balance = create(:pix_charge, account: account, deal: deal, amount: 750)

    deposit.confirm_payment!
    expect(deal.reload).to be_open

    balance.confirm_payment!
    expect(deal.reload).to be_won
    expect(deal.pipeline_stage).to eq(won_stage)
  end

  it 'leaves closed deals alone' do
    deal.update!(status: 'lost', pipeline_stage: new_stage, lost_reason: create(:deal_loss_reason, account: account))

    described_class.new(deal: deal, event: :pix_paid).perform

    expect(deal.reload).to be_lost
  end

  it 'is wired to proposals and Pix charges' do
    proposal = create(:proposal, account: account, deal: deal, status: 'sent',
                                 proposal_items_attributes: [{ name: 'Projeto', quantity: 1, unit_price: 1200 }])
    proposal.update!(status: 'accepted')
    expect(deal.reload.pipeline_stage).to eq(awaiting_payment)

    charge = create(:pix_charge, account: account, proposal: proposal, amount: 1200)
    charge.confirm_payment!
    expect(deal.reload).to be_won
  end
end
