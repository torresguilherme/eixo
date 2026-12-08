puts "RESULT msg_ds=#{Message.default_scopes.map(&:to_sql).inspect}"
puts "RESULT deal_ds=#{Deal.default_scopes.map(&:to_sql).inspect}"
puts "RESULT conv_ds=#{Conversation.default_scopes.map(&:to_sql).inspect}"
puts "RESULT tt_ds=#{TrackingTouchpoint.default_scopes.map(&:to_sql).inspect}"
drel = Deal.where(account_id: 1, contact_id: [88], status: :won).group(:contact_id)
begin
  puts "RESULT deal_min=#{drel.minimum(:created_at).inspect}"
rescue => e
  puts "RESULT deal_min_error=#{e.message.slice(0,120)}"
end
arel = drel.reorder(nil)
puts "RESULT deal_min_reordered=#{arel.minimum(:created_at).inspect}"
