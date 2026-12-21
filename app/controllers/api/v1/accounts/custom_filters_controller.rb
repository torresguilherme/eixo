class Api::V1::Accounts::CustomFiltersController < Api::V1::Accounts::BaseController
  before_action :check_authorization
  before_action :fetch_custom_filters, only: [:index]
  before_action :fetch_custom_filter, only: [:show, :update, :destroy]
  before_action :validate_visibility, only: [:create, :update]
  before_action :validate_query_timezones, only: [:create, :update]
  rescue_from ActiveRecord::StaleObjectError, with: :render_stale_view

  DEFAULT_FILTER_TYPE = 'conversation'.freeze

  def index; end

  def show; end

  def create
    @custom_filter = Current.account.custom_filters.build(permitted_payload.except(:lock_version).merge(user: Current.user))
    return unless authorize_view_type(@custom_filter.filter_type)

    # Serialize publication and the per-user creation limit within the account.
    Current.account.with_lock { @custom_filter.save! }
  end

  def update
    attributes = permitted_payload.except(:filter_type, :lock_version)
    publishing = attributes[:shared] == true && !@custom_filter.shared?
    version = permitted_payload[:lock_version]
    require_view_version(version) if version_required? || publishing || permitted_payload.key?(:lock_version)
    return @custom_filter.update!(attributes) unless publishing

    Current.account.with_lock { @custom_filter.update!(attributes) }
  end

  def destroy
    require_view_version(params[:lock_version]) if version_required? || params.key?(:lock_version)
    @custom_filter.destroy!
    head :no_content
  end

  private

  def fetch_custom_filters
    filter_type = params[:filter_type] || DEFAULT_FILTER_TYPE
    return unless authorize_view_type(filter_type)

    @custom_filters = Current.account.custom_filters.where(filter_type: filter_type).visible_to(Current.user).order(:id)
  end

  def fetch_custom_filter
    views = Current.account.custom_filters
    views = action_name == 'show' ? views.visible_to(Current.user) : views.where(user: Current.user)
    @custom_filter = views.find(params[:id])
    authorize_view_type(@custom_filter.filter_type)
  end

  def authorize_view_type(filter_type)
    unless CustomFilter.filter_types.key?(filter_type)
      render_could_not_create_error(I18n.t('errors.custom_filters.invalid_type'))
      return false
    end

    authorize(Contact, :filter?) if filter_type == 'contact'
    authorize_crm_list(Deal, 'crm_pipeline') if filter_type == 'deal'
    authorize_crm_list(Company, 'companies') if filter_type == 'company'
    true
  end

  def authorize_crm_list(model, feature)
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?(feature)

    authorize(model, :index?)
  end

  def permitted_payload
    @permitted_payload ||= params.require(:custom_filter).permit(
      :name,
      :filter_type,
      :shared,
      :lock_version,
      query: {}
    )
  end

  def require_view_version(version)
    return if (version.is_a?(Integer) || version.is_a?(String)) && version.to_s == @custom_filter.lock_version.to_s

    raise ActiveRecord::StaleObjectError.new(@custom_filter, action_name)
  end

  def version_required?
    @custom_filter.deal? || @custom_filter.company? || @custom_filter.shared?
  end

  def validate_visibility
    payload = params.require(:custom_filter)
    return if !payload.key?(:shared) || [true, false].include?(payload[:shared])

    render_could_not_create_error(I18n.t('errors.custom_filters.invalid_visibility'))
  end

  def render_stale_view
    render json: { error: I18n.t('errors.custom_filters.stale_view') }, status: :conflict
  end

  def validate_query_timezones
    query = permitted_payload.fetch(:query, {})
    return unless query.key?(:payload)

    payload = query[:payload]
    unless payload.is_a?(Array) && payload.all?(ActionController::Parameters)
      raise CustomExceptions::CustomFilter::InvalidValue.new(attribute_name: 'payload')
    end

    payload.each do |condition|
      ::Filters::DateFilterHelper.timezone(condition[:timezone]) if condition.key?(:timezone)
    end
  rescue CustomExceptions::CustomFilter::InvalidValue => e
    render_could_not_create_error(e.message)
  end
end
