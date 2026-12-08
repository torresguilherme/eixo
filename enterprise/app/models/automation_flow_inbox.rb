# Binds a Salesbot flow to an inbox (channel). A flow with no rows of these applies to the
# whole account; the presence of rows narrows it to those inboxes.
# == Schema Information
#
# Table name: automation_flow_inboxes
#
#  id                 :bigint           not null, primary key
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  automation_flow_id :bigint           not null
#  inbox_id           :bigint           not null
#
# Indexes
#
#  idx_on_automation_flow_id_inbox_id_303bfd4463  (automation_flow_id,inbox_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (automation_flow_id => automation_flows.id)
#  fk_rails_...  (inbox_id => inboxes.id)
#
class AutomationFlowInbox < ApplicationRecord
  belongs_to :automation_flow
  belongs_to :inbox
end
