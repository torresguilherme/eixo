json.payload do
  json.partial! 'api/v1/models/finance_transaction', formats: [:json], finance_transaction: @finance_transaction
  json.refunds @finance_transaction.reversals.sort_by(&:id) do |refund|
    json.extract! refund, :id, :status
    json.amount refund.amount.to_f
    json.paid_on refund.paid_on&.iso8601
  end
end
