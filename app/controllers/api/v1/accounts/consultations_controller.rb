class Api::V1::Accounts::ConsultationsController < Api::V1::Accounts::BaseController
  include ConsultationsFeatureGate
  include DateRangeParams
  include FilterValues

  RESULTS_PER_PAGE = 25
  ATTRIBUTE_FILTERS = %i[status professional_id contact_id].freeze

  filter_values :status, Consultation::STATUSES.keys

  before_action -> { check_authorization(Consultation) }
  before_action :fetch_consultation, only: [:show, :update, :destroy]

  def index
    return render_invalid_filter_value if invalid_filter_value?
    return render_invalid_date_range if invalid_date_range?

    @current_page = params[:page] || 1
    @consultations = filtered_consultations
    @consultations_count = @consultations.total_count
  end

  def show; end

  def create
    @consultation = Current.account.consultations.create!(permitted_params.merge(created_by: Current.user))
  end

  def update
    @consultation.update!(permitted_params)
  end

  def destroy
    @consultation.destroy!
    head :ok
  end

  private

  def filtered_consultations
    consultations = apply_attribute_filters(base_consultations)
    consultations = apply_date_filters(consultations)
    apply_search_filter(consultations).page(@current_page).per(RESULTS_PER_PAGE)
  end

  def apply_attribute_filters(consultations)
    ATTRIBUTE_FILTERS.reduce(consultations) do |scope, attribute|
      params[attribute].present? ? scope.where(attribute => params[attribute]) : scope
    end
  end

  def apply_date_filters(consultations)
    consultations = consultations.scheduled_from(parsed_date_param(:start_date)) if params[:start_date].present?
    consultations = consultations.scheduled_until(parsed_date_param(:end_date)) if params[:end_date].present?
    consultations
  end

  def base_consultations
    Current.account.consultations.ordered.includes(:contact, :professional)
  end

  # Free-text search across the consultation notes and the contact name.
  def apply_search_filter(consultations)
    query = params[:q].to_s.strip
    return consultations if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    columns = [Consultation.arel_table[:notes], Contact.arel_table[:name]]
    conditions = columns.map { |column| Arel::Nodes::InfixOperation.new('ILIKE', column, Arel::Nodes.build_quoted(pattern)) }

    consultations.left_joins(:contact).where(conditions.reduce { |node, condition| node.or(condition) })
  end

  def fetch_consultation
    @consultation = Current.account.consultations.find(params[:id])
  end

  def permitted_params
    params.require(:consultation).permit(
      :contact_id, :professional_id, :status, :scheduled_at, :notes
    )
  end
end
