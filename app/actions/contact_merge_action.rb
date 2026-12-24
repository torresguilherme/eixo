class ContactMergeAction
  include Events::Types

  BUSINESS_RECORDS = %i[
    deals proposals proposal_documents pix_charges calendar_events consultations crm_tasks tracking_clicks tracking_touchpoints
  ].freeze

  pattr_initialize [:account!, :base_contact!, :mergee_contact!]

  def perform
    # This case happens when an agent updates a contact email in dashboard,
    # while the contact also update his email via email collect box
    return @base_contact if base_contact.id == mergee_contact.id

    ActiveRecord::Base.transaction do
      validate_contacts
      merge_conversations
      merge_messages
      merge_contact_inboxes
      merge_contact_notes
      merge_calls
      merge_business_records
      Contacts::ConsentMerge.new(@base_contact, @mergee_contact).perform
      AiAgents::ContactMemoryMerge.new(@base_contact, @mergee_contact).perform
      merge_and_remove_mergee_contact
    end
    @base_contact
  end

  private

  def validate_contacts
    return if belongs_to_account?(@base_contact) && belongs_to_account?(@mergee_contact)

    raise StandardError, 'contact does not belong to the account'
  end

  def belongs_to_account?(contact)
    @account.id == contact.account_id
  end

  def merge_conversations
    Conversation.where(contact_id: @mergee_contact.id).update(contact_id: @base_contact.id)
  end

  def merge_contact_notes
    Note.where(contact_id: @mergee_contact.id, account_id: @mergee_contact.account_id).update(contact_id: @base_contact.id)
  end

  def merge_messages
    Message.where(sender: @mergee_contact).update(sender: @base_contact)
  end

  def merge_contact_inboxes
    ContactInbox.where(contact_id: @mergee_contact.id).update(contact_id: @base_contact.id)
  end

  def merge_calls
    # overridden in enterprise/app/actions/enterprise/contact_merge_action.rb
  end

  # Deals, proposals, charges, receipts, appointments and tasks of the merged contact stay with
  # the one that remains; otherwise removing the merged contact would delete its deals.
  def merge_business_records
    FinanceTransaction.relink_all!(:contact_id, from: @mergee_contact, to: @base_contact)
    BUSINESS_RECORDS.each do |name|
      @mergee_contact.public_send(name).update_all(contact_id: @base_contact.id) # rubocop:disable Rails/SkipsModelValidations
    end
  end

  def merge_and_remove_mergee_contact
    mergable_attribute_keys = %w[identifier name email phone_number additional_attributes custom_attributes]
    base_contact_attributes = base_contact.attributes.slice(*mergable_attribute_keys).compact_blank
    mergee_contact_attributes = mergee_contact.attributes.slice(*mergable_attribute_keys).compact_blank

    # attributes in base contact are given preference
    merged_attributes = mergee_contact_attributes.deep_merge(base_contact_attributes)
    merged_attributes['contact_type'] = higher_contact_type

    @mergee_contact.reload.destroy!
    Rails.configuration.dispatcher.dispatch(CONTACT_MERGED, Time.zone.now, contact: @base_contact)
    @base_contact.update!(merged_attributes)
  end

  def higher_contact_type
    [base_contact, mergee_contact].map(&:contact_type).max_by { |type| Contact.contact_types[type] }
  end
end

ContactMergeAction.prepend_mod_with('ContactMergeAction')
