json.payload do
  json.partial! 'api/v1/models/proposal', formats: [:json], proposal: @proposal
  # Only the detail page shows how much of the total already arrived by Pix.
  json.paid_amount @proposal.pix_charges.paid.sum(:amount).to_f
end
