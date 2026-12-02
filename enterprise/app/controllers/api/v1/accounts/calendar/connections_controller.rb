class Api::V1::Accounts::Calendar::ConnectionsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CalendarFeatureGate

  before_action -> { check_authorization(CalendarConnection) }
  before_action :fetch_calendar_connection, only: [:destroy]

  def index
    @calendar_connections = Current.account.calendar_connections.where(user_id: Current.user.id).order(:id)
  end

  def authorization
    unless GoogleCalendar::Configuration.configured?
      return render json: { error: I18n.t('calendar.errors.not_configured') }, status: :unprocessable_entity
    end

    @authorization_url = GoogleCalendar::Oauth.authorization_url(account: Current.account, user: Current.user)
  end

  def destroy
    @calendar_connection.destroy!
    head :ok
  end

  private

  def fetch_calendar_connection
    @calendar_connection = Current.account.calendar_connections.where(user_id: Current.user.id).find(params[:id])
  end
end
