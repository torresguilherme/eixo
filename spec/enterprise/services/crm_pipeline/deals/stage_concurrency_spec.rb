require 'rails_helper'
require 'timeout'
require 'concurrent'

# The status/stage guarantee has to hold across independent transactions, so
# these examples drive real threads on their own database connections. A
# same-thread sequence cannot reproduce the race the row lock protects against.
# A cross-cutting lock protocol rather than a single class, so a descriptive
# string is more accurate than naming one of the collaborators.
RSpec.describe 'CRM pipeline stage/deal concurrency' do # rubocop:disable RSpec/DescribeClass
  # The threads must see committed setup, so the example cannot run inside the
  # default per-example transaction.
  self.use_transactional_tests = false

  let(:account) { create(:account) }
  let(:other_account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let!(:open_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 0) }

  after do
    perform_enqueued_jobs(only: ActiveRecord::DestroyAssociationAsyncJob) do
      account.destroy!
      other_account.destroy!
    end
  end

  def in_thread(&)
    Thread.new do
      ActiveRecord::Base.connection_pool.with_connection(&)
    end
  end

  def build_deal(name, stage_id)
    Deal.new(
      account_id: account.id,
      pipeline_id: pipeline.id,
      pipeline_stage_id: stage_id,
      name: name,
      value: 0,
      status: 'open'
    )
  end

  it 'makes a stage-type change wait for an in-flight deal write and then refuse' do
    inserted = Queue.new
    release = Queue.new

    writer = in_thread do
      Deal.transaction do
        deal = build_deal('In flight', open_stage.id)
        deal.save! # takes the stage row lock and leaves the deal uncommitted
        inserted << deal.id
        Timeout.timeout(10) { release.pop }
      end
      :written
    end

    expect(Timeout.timeout(10) { inserted.pop }).to be_a(Integer)

    updater = in_thread do
      PipelineStage.find(open_stage.id).update!(stage_type: 'won')
      :updated
    rescue ActiveRecord::RecordInvalid => e
      e
    end

    # Blocked on the stage row lock held by the still-open deal transaction.
    expect(updater.join(0.5)).to be_nil

    release << true
    expect(writer.value).to eq(:written)
    updater.join(10)

    expect(updater.value).to be_a(ActiveRecord::RecordInvalid)
    expect(open_stage.reload.stage_type).to eq('open')
    expect(Deal.where(name: 'In flight')).to exist
  end

  it 'makes a deal write wait for an in-flight stage-type change and then refuse' do
    changed = Queue.new
    release = Queue.new

    changer = in_thread do
      PipelineStage.transaction do
        stage = PipelineStage.lock.find(open_stage.id)
        stage.update!(stage_type: 'won')
        changed << true
        Timeout.timeout(10) { release.pop }
      end
      :changed
    end

    expect(Timeout.timeout(10) { changed.pop }).to be(true)

    writer = in_thread do
      build_deal('Blocked writer', open_stage.id).save!
      :written
    rescue ActiveRecord::RecordInvalid => e
      e
    end

    expect(writer.join(0.5)).to be_nil

    release << true
    expect(changer.value).to eq(:changed)
    writer.join(10)

    expect(writer.value).to be_a(ActiveRecord::RecordInvalid)
    expect(Deal.where(name: 'Blocked writer')).not_to exist
    expect(open_stage.reload.stage_type).to eq('won')
  end

  it "moves two deals into each other's stages without deadlocking" do
    other_open_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 2)
    first_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
    second_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: other_open_stage)

    barrier = Concurrent::CyclicBarrier.new(2)
    threads = [
      in_thread do
        barrier.wait
        CrmPipeline::Deals::MoveStageService.new(deal: Deal.find(first_deal.id), stage_id: other_open_stage.id).perform
        :first
      end,
      in_thread do
        barrier.wait
        CrmPipeline::Deals::MoveStageService.new(deal: Deal.find(second_deal.id), stage_id: open_stage.id).perform
        :second
      end
    ]

    results = threads.map { |thread| Timeout.timeout(15) { thread.value } }

    expect(results).to contain_exactly(:first, :second)
    expect(first_deal.reload.pipeline_stage).to eq(other_open_stage)
    expect(second_deal.reload.pipeline_stage).to eq(open_stage)
  end

  it 'locks per stage, leaving an unrelated account untouched' do
    other_pipeline = create(:pipeline, account: other_account)
    other_stage = create(:pipeline_stage, account: other_account, pipeline: other_pipeline, stage_type: 'open')

    locked = Queue.new
    release = Queue.new
    holder = in_thread do
      PipelineStage.transaction do
        PipelineStage.lock.find(open_stage.id)
        locked << true
        Timeout.timeout(10) { release.pop }
      end
      :released
    end

    expect(Timeout.timeout(10) { locked.pop }).to be(true)

    updater = in_thread do
      PipelineStage.find(other_stage.id).update!(stage_type: 'won')
      :updated
    end

    expect(updater.join(5)).not_to be_nil
    expect(updater.value).to eq(:updated)
    expect(other_stage.reload.stage_type).to eq('won')

    release << true
    expect(holder.value).to eq(:released)
  end
end
