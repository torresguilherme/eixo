# frozen_string_literal: true

class Api::V1::Accounts::HostedDemosController < Api::V1::Accounts::BaseController
  def show
    demo = Current.account.hosted_demo
    return head :not_found unless demo

    now = Time.current
    render json: { status: demo.status_at(now), starts_at: demo.starts_at, expires_at: demo.expires_at,
                   retention_ends_at: demo.retention_ends_at, server_time: now, sample_available: false,
                   notices: demo.notices.where(due_at: ..now).order(:due_at, :id).as_json(only: [:kind, :due_at]) }
  end
end
