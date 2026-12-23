# Confirms Pix charges from a payment notification in the Banco Central "API Pix" format,
# the one Brazilian PSPs (Efí, Inter, Sicoob, Itaú, Banco do Brasil and others) post to the
# webhook registered on a Pix key:
#
#   { "pix": [{ "endToEndId": "E...", "txid": "EIXO123", "valor": "110.00", "horario": "..." }] }
#
# Each received Pix is matched to a pending charge of the account by its txid (the one the
# charge's QR Code carries). A Pix that pays less than the charge, or that names no known
# txid, is left alone: the charge stays pending for a person to check. Providers retry and
# batch notifications, so confirming an already paid charge is a no-op.
class Pix::BacenWebhookService
  pattr_initialize [:account!, :payload!]

  # Returns the number of charges this notification confirmed.
  def perform
    entries.count { |entry| confirm(entry) }
  end

  private

  def entries
    Array(payload['pix']).select { |entry| entry.respond_to?(:to_h) }.map { |entry| entry.to_h.with_indifferent_access }
  end

  def confirm(entry)
    charge = charge_for(entry[:txid])
    return log_unmatched(entry) if charge.nil?
    return log_skip(charge, entry, 'amount_below_charge') unless covers?(charge, entry[:valor])

    charge.confirm_payment!(end_to_end_id: entry[:endToEndId].presence)
    true
  end

  def charge_for(txid)
    return if txid.blank?

    account.pix_charges.pending.find_by('LOWER(txid) = ?', txid.to_s.downcase)
  end

  def covers?(charge, valor)
    BigDecimal(valor.to_s) >= charge.amount
  rescue ArgumentError, TypeError
    false
  end

  # A second Pix for a charge already paid is real money with nothing to confirm: it is
  # logged for a person to check. The provider repeating the same notification is not.
  def log_unmatched(entry)
    paid = account.pix_charges.paid.where.not(end_to_end_id: [nil, entry[:endToEndId]])
                  .find_by('LOWER(txid) = ?', entry[:txid].to_s.downcase)
    paid && entry[:endToEndId].present? ? log_skip(paid, entry, 'already_paid_by_another_pix') : false
  end

  def log_skip(charge, entry, reason)
    Rails.logger.warn("[Pix::BacenWebhookService] account=#{account.id} charge=#{charge.id} #{reason} " \
                      "end_to_end_id=#{entry[:endToEndId]}")
    false
  end
end
