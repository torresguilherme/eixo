# frozen_string_literal: true

class DeviseOverrides::RegistrationsController < DeviseTokenAuth::RegistrationsController
  prepend_before_action :block_official_demo_registration, if: :registration_mutation?

  private

  def registration_mutation?
    action_name.in?(%w[create destroy])
  end

  def block_official_demo_registration
    head :not_found if HostedDemo::Configuration.enabled?
  end
end
