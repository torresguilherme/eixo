json.next_before_id @next_before_id
json.payload @pix_receipts do |receipt|
  json.extract! receipt, :id, :description
  json.amount receipt.amount.to_f
  json.paid_at receipt.paid_at&.to_i
end
