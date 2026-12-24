# The only way a communication preference changes: it updates the current state and keeps the history.
class Contacts::ConsentRecorder
  PURPOSES = { 'granted' => 'marketing', 'revoked' => 'marketing', 'blocked' => 'all_contact', 'unblocked' => 'all_contact' }.freeze

  def initialize(contact, decision:, source:, **details)
    @contact = contact
    @decision = decision.to_s
    @source = source.to_s
    @details = details.slice(:note, :recorded_by, :message_id, :inbox_id)
  end

  def perform
    @contact.with_lock do
      ContactConsentEvent.create!(
        account_id: @contact.account_id, contact: @contact, decision: @decision, source: @source,
        purpose: PURPOSES.fetch(@decision, 'marketing'), **@details
      )
      preference = ContactCommunicationPreference.for(@contact)
      preference.update!(changes(preference))
      preference
    end
  end

  private

  def changes(preference)
    now = Time.current
    case @decision
    when 'granted' then { marketing_status: :granted, marketing_changed_at: now, do_not_contact: false, do_not_contact_at: nil }
    when 'revoked' then { marketing_status: :revoked, marketing_changed_at: now }
    when 'blocked' then { marketing_status: :revoked, marketing_changed_at: now, do_not_contact: true, do_not_contact_at: now }
    # Leaving the do-not-contact list is not a new marketing consent.
    when 'unblocked' then { do_not_contact: false, do_not_contact_at: nil, marketing_changed_at: preference.marketing_changed_at }
    end
  end
end
