c = Conversation.find(76)
puts "RESULT conv contact=#{c.contact_id} name=#{c.contact&.name}"
puts "RESULT proposals_all=#{Proposal.order(:id).pluck(:id, :contact_id, :number, :title).inspect}"
puts "RESULT pix_all=#{PixCharge.order(:id).pluck(:id, :contact_id, :amount, :description).inspect}"
