c = Conversation.where(account_id: 1).order(:id).find do |x|
  x.contact_id && Proposal.where(contact_id: x.contact_id).none? && PixCharge.where(contact_id: x.contact_id).none?
end
puts "RESULT conv_id=#{c&.id} display=#{c&.display_id} contact=#{c&.contact_id} name=#{c&.contact&.name.inspect}"
puts "RESULT total_conv=#{Conversation.where(account_id: 1).count}"
