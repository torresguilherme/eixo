class CrmPipeline::Deals::BulkEdit
  MAX_RECORDS = 25
  OPERATIONS = %w[assignee stage expected_close_date source].freeze

  def initialize(account_user:, payload:)
    @account_user = account_user
    @account = account_user.account
    @operation = payload[:operation]
    @value = payload[:value]
    @records = payload[:records]
  end

  def valid?
    OPERATIONS.include?(@operation) && valid_records? && valid_change?
  end

  def perform
    @records.map { |record| edit(record) }
  end

  private

  def valid_records?
    return false unless @records.is_a?(Array) && @records.size.between?(1, MAX_RECORDS)
    return false unless @records.all? { |record| valid_record?(record) }

    @records.pluck(:id).uniq.size == @records.size
  end

  def valid_record?(record)
    record.is_a?(Hash) && positive_id?(record[:id]) && record[:revision].is_a?(String) && record[:revision].size.between?(1, 32)
  end

  def valid_change?
    case @operation
    when 'assignee'
      return true if @value == 'unassigned'

      @assignee = @account.users.find_by(id: @value) if positive_id?(@value)
    when 'stage'
      @stage = @account.pipeline_stages.find_by(id: @value, stage_type: :open) if positive_id?(@value)
    when 'source'
      valid_source?
    else
      valid_date?
    end
  end

  def valid_source?
    @value.is_a?(String) && @value.length <= 255
  end

  def valid_date?
    return true if @value == ''
    return false unless @value.is_a?(String) && @value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    @date = Date.iso8601(@value)
  rescue Date::Error
    false
  end

  def positive_id?(value)
    value.is_a?(Integer) && value.positive?
  end

  def edit(record)
    id = record[:id]
    Deal.transaction(requires_new: true) do
      deal = @account.deals.visible_to(@account_user).lock.find(id)
      next { id: id, status: 'stale' } unless deal.updated_at.utc.iso8601(6) == record[:revision]

      apply(deal)
      { id: id, status: 'updated' }
    end
  rescue ActiveRecord::RecordNotFound
    { id: id, status: 'unavailable' }
  rescue ActiveRecord::RecordInvalid, CustomExceptions::Deal::InvalidOperation
    { id: id, status: 'invalid' }
  end

  def apply(deal)
    case @operation
    when 'assignee'
      @account.account_users.lock.find_by!(user_id: @assignee.id) if @assignee
      deal.update!(assignee: @assignee)
    when 'stage'
      @stage.lock!
      raise ActiveRecord::RecordNotFound unless @stage.open?

      CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: @stage.id, user: @account_user.user).perform
    when 'expected_close_date'
      deal.update!(expected_close_date: @date)
    when 'source'
      deal.update!(source: @value.strip.presence)
    end
  end
end
