# Be sure to restart your server when you modify this file.

# Configure sensitive parameters which will be filtered from the log file.
Rails.application.config.filter_parameters += [
  :password, :secret, :_key, :auth, :crypt, :salt, :certificate, :otp, :access, :private, :protected, :ssn,
  :simulation, :scenario, :review, :recordings, :memory, :suggestion_content, :install_url,
  :otp_secret, :otp_code, :backup_code, :mfa_token, :otp_backup_codes
]

# Canned response `files` are signed blob ids, which open the file without a session.
Rails.application.config.filter_parameters += [/\Afiles\z/]

# Regex to filter all occurrences of 'token' in keys except for 'website_token'
filter_regex = /\A(?!.*\bwebsite_token\b).*token/i

# Apply the regex for filtering
Rails.application.config.filter_parameters += [filter_regex]

# Active Record logs SQL bind values at DEBUG independently of request parameters.
# The account Pix signing secret is stored inside internal_attributes.
ActiveSupport.on_load(:active_record) do
  self.filter_attributes += [/\Atoken\z/, :internal_attributes, :public_token, :webhook_token]
end
