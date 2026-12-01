class BackfillDealStatusFromStage < ActiveRecord::Migration[8.0]
  BATCH_SIZE = 500
  NOTE = 'backfill: deal status aligned to pipeline stage'.freeze

  def up
    perform
  end

  def down
    raise ActiveRecord::IrreversibleMigration, 'Rewritten deal outcomes cannot be reversed safely'
  end

  # Reports the divergent deals and the missing stages without writing anything.
  def diagnose
    anomalies = anomalous_deals.map { |deal, stage| anomaly_details(deal, stage) }

    {
      total: anomalies.size,
      by_pipeline: anomalies.group_by { |anomaly| anomaly[:pipeline_id] }.transform_values(&:size),
      by_status: anomalies.group_by { |anomaly| anomaly[:status] }.transform_values(&:size),
      missing_stage: anomalies.count { |anomaly| anomaly[:stage_id].nil? },
      anomalies: anomalies
    }
  end

  # Repairs deals whose status no longer matches their stage type:
  # - a terminal deal sitting in a non-matching stage is relocated to a terminal
  #   stage of the matching type, created on demand when the pipeline has none;
  # - an open deal sitting in a terminal stage adopts that stage's status.
  # Each repair appends a DealStageChange with a nil author and an identifying
  # note. Only divergent rows are written and repeated runs are no-ops.
  def perform
    @created_stages = 0
    @terminal_stages = {}

    migrated = 0
    skipped = 0

    each_anomalous_deal do |deal, stage|
      if stage.nil?
        skipped += 1
        next
      end

      # The deal correction and its history entry commit together, so a failure
      # while writing the history leaves the deal untouched.
      ActiveRecord::Base.transaction { repair(deal, stage) }
      migrated += 1
    end

    { migrated: migrated, skipped: skipped, stages_created: @created_stages }
  end

  private

  # Migration-owned copies of the tables involved. They deliberately do not use
  # the application models, so this data migration keeps working even if the
  # models change later. The stage and status enums share the same integer
  # mapping (open: 0, won: 1, lost: 2).
  def stage_model
    @stage_model ||= Class.new(ActiveRecord::Base) do
      self.table_name = 'pipeline_stages'

      enum :stage_type, { open: 0, won: 1, lost: 2 }
    end
  end

  def deal_model
    @deal_model ||= Class.new(ActiveRecord::Base) do
      self.table_name = 'deals'

      enum :status, { open: 0, won: 1, lost: 2 }
    end
  end

  def stage_change_model
    @stage_change_model ||= Class.new(ActiveRecord::Base) do
      self.table_name = 'deal_stage_changes'
    end
  end

  # Yields every deal whose status does not match its stage type, as well as
  # deals pointing at a missing stage (yielded with a nil stage).
  def each_anomalous_deal
    stages_by_id = stage_model.all.index_by(&:id)

    deal_model.find_each(batch_size: BATCH_SIZE) do |deal|
      stage = stages_by_id[deal.pipeline_stage_id]
      next if stage && stage.stage_type == deal.status

      yield deal, stage
    end
  end

  def anomalous_deals
    deals = []
    each_anomalous_deal { |deal, stage| deals << [deal, stage] }
    deals
  end

  def anomaly_details(deal, stage)
    {
      deal_id: deal.id,
      account_id: deal.account_id,
      pipeline_id: deal.pipeline_id,
      status: deal.status,
      stage_id: stage&.id,
      stage_type: stage&.stage_type
    }
  end

  def repair(deal, stage)
    return repair_open_deal(deal, stage) if deal.open?

    repair_terminal_deal(deal, stage)
  end

  def repair_open_deal(deal, stage)
    from_status = deal_model.statuses[deal.status]
    deal.update!(status: stage.stage_type)
    record_change(deal, from_stage: stage, to_stage: stage, from_status: from_status)
  end

  def repair_terminal_deal(deal, stage)
    target = terminal_stage_for(deal)
    from_status = deal_model.statuses[deal.status]
    deal.update!(pipeline_stage_id: target.id)
    record_change(deal, from_stage: stage, to_stage: target, from_status: from_status)
  end

  def terminal_stage_for(deal)
    key = [deal.pipeline_id, deal.status]

    @terminal_stages[key] ||= stage_model.where(pipeline_id: deal.pipeline_id, stage_type: deal.status).order(:position, :id).first ||
                              create_terminal_stage(deal)
  end

  def create_terminal_stage(deal)
    @created_stages += 1

    stage_model.create!(
      account_id: deal.account_id,
      pipeline_id: deal.pipeline_id,
      name: deal.status.capitalize,
      stage_type: deal.status,
      position: next_position(deal.pipeline_id)
    )
  end

  def next_position(pipeline_id)
    (stage_model.where(pipeline_id: pipeline_id).maximum(:position) || 0) + 1
  end

  def record_change(deal, from_stage:, to_stage:, from_status:)
    stage_change_model.create!(
      account_id: deal.account_id,
      deal_id: deal.id,
      from_stage_id: from_stage.id,
      to_stage_id: to_stage.id,
      from_status: from_status,
      to_status: stage_model.stage_types[to_stage.stage_type],
      changed_at: Time.current,
      note: NOTE
    )
  end
end
