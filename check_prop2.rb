p = Proposal.find_by(number: 'ORC-20261202-1238') || Proposal.order(:id).last
puts "RESULT proposal=#{p&.id} number=#{p&.number} title=#{p&.title} status=#{p&.status} subtotal=#{p&.subtotal} discount=#{p&.discount_value} total=#{p&.total} currency=#{p&.currency}"
p&.proposal_items&.each { |i| puts "RESULT item=#{i.id} name=#{i.name} qty=#{i.quantity} unit=#{i.unit_price} total=#{i.total}" }
puts "RESULT proposals_total=#{Proposal.count} items_total=#{ProposalItem.count}"
