# frozen_string_literal: true

module AccountHostedDemo
  extend ActiveSupport::Concern

  included do
    has_one :hosted_demo, dependent: :destroy
  end

  def hosted_demo_account?
    custom_attributes[HostedDemo::MARKER] == true
  end
end
