# frozen_string_literal: true

class HostedDemo::Registration
  class CapacityReached < StandardError; end

  FEATURES = %w[companies crm_pipeline catalog proposals finance calendar reports].freeze
  ADMISSION_LOCK_CONFIG = 'ENABLE_ACCOUNT_SIGNUP'.freeze

  def initialize(attributes)
    @attributes = attributes
  end

  def perform
    InstallationConfig.find_by!(name: ADMISSION_LOCK_CONFIG).with_lock do
      raise CapacityReached if HostedDemo.reserving_capacity(Time.current).count >= HostedDemo::Configuration.capacity

      user, account = I18n.with_locale(:pt_BR) { AccountBuilder.new(**builder_attributes).perform }
      account.disable_features(*(account.enabled_features.keys - FEATURES))
      account.enable_features(*FEATURES)
      account.save!
      HostedDemo.create!(user: user, account: account, consented_at: Time.current, policy_version: HostedDemo::Configuration.policy_version)
    end
  end

  private

  def builder_attributes
    {
      email: @attributes.fetch(:email), account_name: @attributes.fetch(:account_name),
      user_full_name: @attributes.fetch(:user_full_name), user_password: @attributes.fetch(:password), hosted_demo: true
    }
  end
end
