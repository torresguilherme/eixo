# frozen_string_literal: true

# Devise keeps its existing mapping and job class while this parent prepares the
# shared content before Action Mailer renders the HTML and plain-text parts.
class AuthenticationMailer < ApplicationMailer
  include FrontendUrlsHelper

  def mail(headers = {}, &)
    @auth_copy = authentication_copy
    super
  end

  private

  def authentication_copy
    case action_name
    when 'confirmation_instructions' then confirmation_copy
    when 'reset_password_instructions'
      copy(:reset, access_url('auth/password/edit', :reset_password_token, @token, with_sso: true))
    when 'unlock_instructions'
      copy(:unlock, unlock_url(@resource, unlock_token: @token))
    when 'password_change' then copy(:password_change)
    when 'email_changed' then copy(:email_changed)
    end
  end

  def confirmation_copy
    if @resource.unconfirmed_email.present?
      copy(:reconfirm, access_url('auth/confirmation', :confirmation_token, @token), email: @resource.unconfirmed_email)
    elsif @resource.confirmed?
      copy(:confirmed, frontend_url('auth/sign_in'))
    else
      membership = @resource.account_users.first
      inviter = membership&.inviter
      return copy(:confirm, access_url('auth/confirmation', :confirmation_token, @token)) unless inviter

      # Generate the raw invitation token once so both MIME alternatives refer to the same token.
      token = @resource.send(:set_reset_password_token)
      copy(:invite, access_url('auth/password/edit', :reset_password_token, token, with_sso: true),
           inviter: inviter.name, team: membership.account.name)
    end
  end

  def access_url(path, token_name, token, with_sso: false)
    query = { token_name => token }
    query[:route_url] = params[:redirect_url] if params[:redirect_url].present?
    query[:sso_account_id] = params[:sso_account_id] if with_sso && params[:sso_account_id].present?
    frontend_url(path, **query)
  end

  def copy(key, url = nil, **interpolations)
    scope = [:transactional_mail, :auth, key]
    {
      heading: I18n.t(:heading, scope: scope, **interpolations),
      description: I18n.t(:description, scope: scope, **interpolations),
      action_label: I18n.t(:action, scope: scope, default: ''),
      action_url: url,
      note: I18n.t(:note, scope: scope, default: '')
    }
  end
end
