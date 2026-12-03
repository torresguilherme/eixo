class Api::V1::Accounts::Calendar::EventsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CalendarFeatureGate
  include Concerns::DateRangeParams
  include Concerns::FilterValues

  RESULTS_PER_PAGE = 25

  filter_values :status, CalendarEvent::STATUSES.keys
  filter_values :kind, CalendarEvent::KINDS.keys

  before_action -> { check_authorization(CalendarEvent) }
  before_action :fetch_calendar_event, only: [:show, :update, :destroy, :sync]

  def index
    return render_invalid_filter_value if invalid_filter_value?
    return render_invalid_date_range if invalid_date_range?

    @current_page = params[:page] || 1
    @calendar_events = filtered_events
    @calendar_events_count = @calendar_events.total_count
  end

  def show; end

  def create
    @calendar_event = Current.account.calendar_events.create!(permitted_params.merge(created_by: Current.user))
  end

  def update
    @calendar_event.update!(permitted_params)
  end

  def destroy
    GoogleCalendar::EventSync.new(@calendar_event).delete
    @calendar_event.destroy!
    head :ok
  end

  def sync
    GoogleCalendar::EventSync.new(@calendar_event).upsert
    render :show
  end

  private

  def filtered_events
    events = base_events
    events = events.where(status: params[:status]) if params[:status].present?
    events = events.where(kind: params[:kind]) if params[:kind].present?
    events = events.where(assigned_to_id: params[:assigned_to_id]) if params[:assigned_to_id].present?
    events = events.where(contact_id: params[:contact_id]) if params[:contact_id].present?
    events = events.where(deal_id: params[:deal_id]) if params[:deal_id].present?
    events = events.starts_from(parsed_date_param(:start_date)) if params[:start_date].present?
    events = events.starts_until(parsed_date_param(:end_date)) if params[:end_date].present?
    apply_search_filter(events).page(@current_page).per(RESULTS_PER_PAGE)
  end

  def base_events
    Current.account.calendar_events.ordered.includes(:contact, :deal, :assigned_to)
  end

  # Free-text search across the event title and location.
  def apply_search_filter(events)
    query = params[:q].to_s.strip
    return events if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    columns = [CalendarEvent.arel_table[:title], CalendarEvent.arel_table[:location]]
    conditions = columns.map { |column| Arel::Nodes::InfixOperation.new('ILIKE', column, Arel::Nodes.build_quoted(pattern)) }

    events.where(conditions.reduce { |node, condition| node.or(condition) })
  end

  def fetch_calendar_event
    @calendar_event = Current.account.calendar_events.find(params[:id])
  end

  def permitted_params
    params.require(:calendar_event).permit(
      :title, :description, :location, :kind, :status, :starts_at, :ends_at,
      :contact_id, :deal_id, :assigned_to_id
    )
  end
end
