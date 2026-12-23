json.id finance_transaction.id
json.account_id finance_transaction.account_id
json.finance_account_id finance_transaction.finance_account_id
json.finance_category_id finance_transaction.finance_category_id
json.contact_id finance_transaction.contact_id
json.deal_id finance_transaction.deal_id
json.created_by_id finance_transaction.created_by_id
json.kind finance_transaction.kind
json.status finance_transaction.status
json.amount finance_transaction.amount.to_f
json.description finance_transaction.description
json.notes finance_transaction.notes
json.due_date finance_transaction.due_date&.iso8601
json.paid_at finance_transaction.paid_at&.to_i
json.pix_charge_id finance_transaction.pix_charge_id
json.paid_on finance_transaction.paid_on&.iso8601
json.overdue finance_transaction.overdue?
json.lock_version finance_transaction.lock_version
json.deletable finance_transaction.deletable?
json.cancelable finance_transaction.cancelable?
json.refundable finance_transaction.refundable?
json.ever_confirmed finance_transaction.ever_confirmed?
json.refunded_amount finance_transaction.refunded_amount.to_f
json.reversal_of_id finance_transaction.reversal_of_id
# Where the payment came from: "manual", or for a Pix receipt who confirmed the charge.
json.confirmation_source finance_transaction.pix_charge&.confirmation_source || ('manual' unless finance_transaction.pix_receipt?)
json.created_at finance_transaction.created_at.to_i
json.updated_at finance_transaction.updated_at.to_i

json.finance_account do
  if finance_transaction.finance_account
    json.id finance_transaction.finance_account.id
    json.name finance_transaction.finance_account.name
    json.currency finance_transaction.finance_account.currency
  end
end

json.finance_category do
  if finance_transaction.finance_category
    json.id finance_transaction.finance_category.id
    json.name finance_transaction.finance_category.name
    json.kind finance_transaction.finance_category.kind
    json.color finance_transaction.finance_category.color
  end
end

json.contact do
  if finance_transaction.contact
    json.id finance_transaction.contact.id
    json.name finance_transaction.contact.name
    json.email finance_transaction.contact.email
    json.phone_number finance_transaction.contact.phone_number
  end
end

json.deal do
  if finance_transaction.deal
    json.id finance_transaction.deal.id
    json.name finance_transaction.deal.name
  end
end
