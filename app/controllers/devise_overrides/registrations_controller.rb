# frozen_string_literal: true

class DeviseOverrides::RegistrationsController < DeviseTokenAuth::RegistrationsController
  prepend_before_action :block_official_demo_registration, only: [:create, :destroy]

  private

  def block_official_demo_registration
    head :not_found if HostedDemo::Configuration.enabled?
  end
end
