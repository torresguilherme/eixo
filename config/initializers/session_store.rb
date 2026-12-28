# Be sure to restart your server when you modify this file.
# Sessions are used only for the super_admin dashboard (flash/CSRF), not for API auth.

boolean = ActiveModel::Type::Boolean.new
secure_cookies = boolean.cast(ENV.fetch('FORCE_SSL', false)) || boolean.cast(ENV.fetch('SECURE_COOKIES', false))

Rails.application.config.session_store :cookie_store,
                                       key: '_chatwoot_session',
                                       same_site: :lax,
                                       secure: secure_cookies,
                                       httponly: true
