json.payload do
  json.partial! 'api/v1/models/proposal', formats: [:json], proposal: @proposal
  # Only the detail page shows how much of the total already arrived by Pix.
  json.payments_visible @payments_visible
  json.paid_amount @payments_visible ? @proposal.pix_charges.paid.sum(:amount).to_f : nil
end
