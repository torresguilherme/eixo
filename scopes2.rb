def t(label)
  yield
  puts "RESULT #{label}=ok"
rescue => e
  puts "RESULT #{label}=ERROR #{e.message.slice(0,90)}"
end
t("msg_group_min") { Message.where(conversation_id: [76], message_type: :incoming).group(:conversation_id).minimum(:created_at) }
t("deal_group_min") { Deal.where(account_id: 1, contact_id: [88], status: :won).group(:contact_id).minimum(:created_at) }
t("deal_group_sum") { Deal.where(account_id: 1, contact_id: [88], status: :won).group(:contact_id).sum(:value) }
t("tt_group_min") { TrackingTouchpoint.where(account_id: 1).group(:contact_id).minimum(:id) }
t("conv_pluck") { Conversation.where(account_id: 1, contact_id: [88]).pluck(:id, :contact_id) }
