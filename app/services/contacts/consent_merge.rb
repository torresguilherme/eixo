# When two contacts become one, the refusal of either of them wins and both histories are kept.
class Contacts::ConsentMerge
  pattr_initialize :base, :merged

  def perform
    other = ContactCommunicationPreference.find_by(contact_id: merged.id)
    absorb(other) if other
    [ContactConsentEvent, OutreachDispatch].each { |model| move(model) }
  end

  private

  def absorb(other)
    preference = ContactCommunicationPreference.for(base)
    if other.marketing_revoked? || preference.marketing_unknown?
      preference.assign_attributes(marketing_status: other.marketing_status, marketing_changed_at: other.marketing_changed_at)
    end
    preference.assign_attributes(do_not_contact: true, do_not_contact_at: other.do_not_contact_at) if other.do_not_contact?
    preference.save!
    other.delete
  end

  def move(model)
    rows = model.where(contact_id: merged.id)
    # Both may have received the same campaign, which is recorded once per contact.
    if model == OutreachDispatch
      repeated = OutreachDispatch.where(contact_id: base.id).where.not(campaign_id: nil).select(:campaign_id)
      rows.where(campaign_id: repeated).delete_all
    end
    rows.update_all(contact_id: base.id) # rubocop:disable Rails/SkipsModelValidations
  end
end
