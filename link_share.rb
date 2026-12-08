Proposal.find(3).update!(contact_id: 88)
PixCharge.where(id: [2, 3]).each { |p| p.update!(contact_id: 88) }
puts "RESULT proposals_88=#{Proposal.where(contact_id: 88).pluck(:id, :number, :status, :public_path).inspect}"
puts "RESULT pix_88=#{PixCharge.where(contact_id: 88).order(:id).pluck(:id, :amount, :status, :public_path).inspect}"
