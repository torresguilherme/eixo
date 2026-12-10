# List of attributed contacts with the milestones of their journey: when they
# first clicked, when they first wrote and when they converted.
class Tracking::Journeys
  DEFAULT_LIMIT = 100
  MAX_LIMIT = 500

  def initialize(account, limit: DEFAULT_LIMIT)
    @account = account
    @limit = limit.to_i.clamp(1, MAX_LIMIT)
  end

  def as_json
    { payload: entries }
  end

  private

  attr_reader :account, :limit

  def first_touchpoints
    @first_touchpoints ||= begin
      first_ids = account.tracking_touchpoints.group(:contact_id).minimum(:id).values
      account.tracking_touchpoints
             .where(id: first_ids)
             .order(occurred_at: :desc)
             .limit(limit)
    end
  end

  def contacts
    @contacts ||= account.contacts.where(id: contact_ids).index_by(&:id)
  end

  def contact_ids
    @contact_ids ||= first_touchpoints.map(&:contact_id)
  end

  def conversations_by_contact
    @conversations_by_contact ||= account.conversations.where(contact_id: contact_ids).pluck(:id, :contact_id)
                                         .group_by { |_id, contact_id| contact_id }
                                         .transform_values { |rows| rows.map(&:first) }
  end

  def first_incoming_message_by_contact
    @first_incoming_message_by_contact ||= conversations_by_contact.transform_values do |conversation_ids|
      conversation_ids.filter_map { |conversation_id| first_incoming_message_by_conversation[conversation_id] }.min
    end
  end

  def first_incoming_message_by_conversation
    @first_incoming_message_by_conversation ||= Message
                                                .where(conversation_id: conversations_by_contact.values.flatten, message_type: :incoming)
                                                .reorder(nil)
                                                .group(:conversation_id)
                                                .minimum(:created_at)
  end

  def first_sale_by_contact
    @first_sale_by_contact ||= Deal
                               .where(account_id: account.id, contact_id: contact_ids, status: :won)
                               .group(:contact_id)
                               .minimum(:created_at)
  end

  def revenue_by_contact
    @revenue_by_contact ||= Deal
                            .where(account_id: account.id, contact_id: contact_ids, status: :won)
                            .group(:contact_id)
                            .sum(:value)
  end

  def entries
    first_touchpoints.filter_map do |touchpoint|
      contact = contacts[touchpoint.contact_id]
      next if contact.nil?

      contact_attributes(contact).merge(touchpoint_attributes(touchpoint), milestone_attributes(contact, touchpoint))
    end
  end

  def contact_attributes(contact)
    { contact_id: contact.id, name: contact.name, phone: contact.phone_number, email: contact.email }
  end

  def touchpoint_attributes(touchpoint)
    {
      channel: touchpoint.channel,
      source: touchpoint.source,
      medium: touchpoint.medium,
      campaign: touchpoint.campaign,
      content: touchpoint.content,
      term: touchpoint.term,
      ref: touchpoint.ref,
      has_click_id: touchpoint.gclid.present? || touchpoint.fbclid.present?
    }
  end

  def milestone_attributes(contact, touchpoint)
    first_sale_at = first_sale_by_contact[contact.id]

    {
      click_at: touchpoint.occurred_at&.iso8601,
      first_message_at: first_incoming_message_by_contact[contact.id]&.iso8601,
      first_sale_at: first_sale_at&.iso8601,
      won: first_sale_at.present?,
      revenue: revenue_by_contact[contact.id].to_f
    }
  end
end
