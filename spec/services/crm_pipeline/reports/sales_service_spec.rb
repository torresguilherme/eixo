require 'rails_helper'

RSpec.describe CrmPipeline::Reports::SalesService do
  let(:account) { create(:account) }
  let(:ana) { create(:user, account: account, name: 'Ana') }
  let(:bia) { create(:user, account: account, name: 'Bia') }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:novo) { create(:pipeline_stage, pipeline: pipeline, name: 'Novo', position: 0) }
  let(:agendado) { create(:pipeline_stage, pipeline: pipeline, name: 'Agendado', position: 1) }
  let(:proposta) { create(:pipeline_stage, pipeline: pipeline, name: 'Proposta', position: 2) }
  let(:ganho) { create(:pipeline_stage, pipeline: pipeline, name: 'Ganho', position: 3, stage_type: 'won') }
  let(:start) { Time.zone.parse('2026-12-01 09:00') }
  let(:range) { start.all_month }
  let(:won_deal) { new_deal(ana, 3000) }
  let(:stuck_deal) { new_deal(ana, 1000) }
  let(:lost_deal) { new_deal(bia, 500) }

  def new_deal(assignee, value)
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: novo, assignee: assignee, value: value)
  end

  def move(deal, stage)
    CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: stage.id).perform
  end

  def report
    described_class.new(account: account, pipeline: pipeline, range: range).perform
  end

  before do
    travel_to(start) { [proposta, won_deal, stuck_deal, lost_deal] }
    travel_to(start + 2.hours) { move(won_deal, agendado) }
    travel_to(start + 6.hours) { move(won_deal, ganho) } # skips Proposta
    travel_to(start + 4.hours) do
      reason = create(:deal_loss_reason, account: account)
      CrmPipeline::Deals::CloseService.new(deal: lost_deal, status: 'lost', lost_reason_id: reason.id).perform
    end
  end

  it 'counts how far deals got, including skipped stages, and the conversion between stages' do
    funnel = travel_to(start + 1.day) { report[:funnel] }

    expect(funnel.map { |row| [row[:name], row[:entered]] }).to eq([['Novo', 3], ['Agendado', 1], ['Proposta', 1]])
    expect(funnel.first[:conversion_rate]).to eq(33.3)
    expect(funnel.last[:conversion_rate]).to eq(100.0) # Proposta -> won
  end

  it 'averages the time deals spent in each stage before moving on' do
    funnel = travel_to(start + 1.day) { report[:funnel] }

    expect(funnel.find { |row| row[:name] == 'Novo' }[:average_hours]).to eq(2.0)
    expect(funnel.find { |row| row[:name] == 'Agendado' }[:average_hours]).to eq(4.0)
  end

  it 'gives the same funnel when the deals are read in many small batches' do
    stub_const("#{described_class}::BATCH_SIZE", 1)
    funnel = travel_to(start + 1.day) { report[:funnel] }

    expect(funnel.map { |row| [row[:name], row[:entered], row[:average_hours]] })
      .to eq([['Novo', 3, 2.0], ['Agendado', 1, 4.0], ['Proposta', 1, nil]])
    expect(funnel.last[:conversion_rate]).to eq(100.0)
  end

  it 'summarises each salesperson' do
    agents = travel_to(start + 1.day) { report[:agents] }

    expect(agents.first).to include(name: 'Ana', created: 2, won: 1, lost: 0, won_value: '3000.0', open_value: '1000.0',
                                    win_rate: 100.0)
    expect(agents.last).to include(name: 'Bia', won: 0, lost: 1, win_rate: 0.0)
  end

  it 'compares the month goals with what was won' do
    create(:crm_goal, account: account, period_start: start, target_value: 10_000, target_won_count: 4)
    create(:crm_goal, account: account, period_start: start, user: ana, target_value: 5000, target_won_count: 2)

    goals = travel_to(start + 1.day) { report[:goals] }

    expect(goals[:team]).to include(target_won_count: 4, won_count: 1, won_value: '3000.0')
    expect(goals[:agents].first).to include(user_id: ana.id, won_count: 1)
  end

  context 'when each agent sees only their own deals' do
    let(:bia_member) { account.account_users.find_by!(user: bia) }

    def report_for(account_user)
      described_class.new(account: account, pipeline: pipeline, range: range, account_user: account_user).perform
    end

    before do
      account.update!(crm_deals_visibility: 'own')
      create(:crm_goal, account: account, period_start: start, target_value: 10_000, target_won_count: 4)
      create(:crm_goal, account: account, period_start: start, user: ana, target_value: 5000, target_won_count: 2)
      create(:crm_goal, account: account, period_start: start, user: bia, target_value: 2000, target_won_count: 1)
    end

    it 'shows an agent only their own and unassigned deals, and only their own goal' do
      result = travel_to(start + 1.day) { report_for(bia_member) }

      expect(result[:agents].pluck(:name)).to eq(['Bia'])
      expect(result[:funnel].first[:entered]).to eq(1)
      expect(result[:goals][:team]).to be_nil
      expect(result[:goals][:agents].pluck(:user_id)).to eq([bia.id])
    end

    it 'keeps the whole report for an administrator' do
      admin = create(:account_user, account: account, role: :administrator)

      result = travel_to(start + 1.day) { report_for(admin) }

      expect(result[:agents].pluck(:name)).to contain_exactly('Ana', 'Bia')
      expect(result[:goals][:team]).to include(won_count: 1)
    end
  end
end
