puts "RESULT proposals_88=#{Proposal.where(contact_id: 88).map { |p| [p.id, p.number, p.status, p.public_path] }.inspect}"
puts "RESULT pix_88=#{PixCharge.where(contact_id: 88).order(:id).map { |p| [p.id, p.amount, p.status, p.public_path] }.inspect}"
