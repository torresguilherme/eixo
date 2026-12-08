t = ProposalTemplate.find_by(name: 'Modelo E2E')
puts "RESULT template=#{t&.id} kind=#{t&.kind} position=#{t&.position} active=#{t&.active} total=#{ProposalTemplate.count}"
