c = FinanceCategory.find_by(name: 'Categoria E2E')
puts "RESULT fin_category=#{c&.id} kind=#{c&.kind} total=#{FinanceCategory.count}"
t = FinanceTransaction.order(:id).last
puts "RESULT fin_tx=#{t&.id} amount=#{t&.amount} kind=#{t&.kind} status=#{t&.status} account=#{t&.finance_account_id} category=#{t&.finance_category_id} total=#{FinanceTransaction.count}"
puts "RESULT accounts=#{FinanceAccount.pluck(:id,:name).inspect}"
d = ProposalDocument.find_by(name: 'Documento E2E')
puts "RESULT proposal_document=#{d&.id} kind=#{d&.kind} total=#{ProposalDocument.count}"
