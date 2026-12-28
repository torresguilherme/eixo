# frozen_string_literal: true

class HostedDemo::DeleteWorkspaceJob < ApplicationJob
  queue_as :low

  def perform(demo_id)
    return unless HostedDemo::Configuration.enabled?

    demo = HostedDemo.find_by(id: demo_id)
    return unless demo

    # Confirmation updates the user before activating the demo. Keep that lock order.
    User.transaction do
      user = User.lock.find_by(id: demo.user_id)
      delete_expired_workspace(demo_id, user)
    end
  end

  private

  def delete_expired_workspace(demo_id, user)
    demo = HostedDemo.ready_for_deletion(Time.current).lock.find_by(id: demo_id)
    return unless demo&.account&.hosted_demo_account?

    account = demo.account
    DeleteObjectJob.perform_now(account)
    user.destroy! if user && !user.account_users.where.not(account_id: account.id).exists?
  end
end
