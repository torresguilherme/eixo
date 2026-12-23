class GoogleCalendar::CallbacksController < ApplicationController
  skip_before_action :verify_authenticity_token, raise: false

  def show
    @account, user = account_and_user_from_state
    return redirect_to_frontend(fallback_redirect) if user.nil?

    persist_connection(@account, user)
    redirect_to_frontend(connection_redirect(@account, 'connected'))
  rescue StandardError => e
    ChatwootExceptionTracker.new(e).capture_exception
    redirect_to_frontend(callback_error_redirect(@account))
  end

  private

  # The signed OAuth state names the account and the user who started the
  # connection; the user must still belong to that account.
  def account_and_user_from_state
    state = GoogleCalendar::Oauth.verify_state(params[:state])
    return if state.blank? || params[:code].blank?

    account = Account.find_by(id: state['account_id'])
    [account, account&.users&.find_by(id: state['user_id'])]
  end

  # Google sends the browser straight here, so every hop back to the dashboard
  # (a different host from the API) is an external redirect and must opt in.
  def redirect_to_frontend(url)
    redirect_to(url, allow_other_host: true)
  end

  def persist_connection(account, user)
    token = GoogleCalendar::Oauth.exchange_code(params[:code])

    connection = account.calendar_connections.find_or_initialize_by(user_id: user.id, provider: :google_calendar)
    connection.update!(
      access_token: token.token,
      refresh_token: token.refresh_token.presence || connection.refresh_token,
      token_expires_at: token.expires_at ? Time.at(token.expires_at).utc : nil,
      email: token_email(token) || connection.email,
      status: :connected,
      last_sync_error: nil
    )
    connection.sync_upcoming_events
  end

  # The `email` scope returns an id_token alongside the access token; it is
  # already trusted because it came directly from Google's token endpoint.
  def token_email(token)
    id_token = token.params['id_token']
    return if id_token.blank?

    JWT.decode(id_token, nil, false)[0]['email']
  rescue StandardError
    nil
  end

  def connection_redirect(account, status)
    "#{GoogleCalendar::Configuration.base_url}/app/accounts/#{account.id}/calendar/connections?status=#{status}"
  end

  def callback_error_redirect(account)
    return fallback_redirect if account.nil?

    connection_redirect(account, 'error')
  end

  def fallback_redirect
    "#{GoogleCalendar::Configuration.base_url}/app"
  end
end
