# A calculation with everything that explains it.
#
# status: complete        every part is known: `total` is what the customer pays
#         subtotal        something else may be charged (see `pending`): there is no total
#         needs_customer  the customer has to say something first (`missing`)
#         needs_company   the company did not register what this depends on (`pending`)
#         refused         the order does not reach a minimum (`refusal`)
#         conflict        two conditions disagree and nobody decided which goes first (`conflicts`)
#
# lines, adjustments: what was added up; trace: every condition looked at and why it counted or not.
CommercialRules::Quote = Struct.new(:status, :lines, :adjustments, :gross, :subtotal, :total, :installments, :missing, :pending, :possible,
                                    :optional, :refusal, :conflicts, :trace, :without_delivery, :book_version, keyword_init: true) do
  def complete?
    status == 'complete'
  end

  # Two quotes with the same fingerprint say the same to the customer.
  def fingerprint
    said = to_h.except(:trace, :book_version)
    Digest::SHA256.hexdigest(said.to_json)
  end
end
