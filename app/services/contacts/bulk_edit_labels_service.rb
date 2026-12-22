class Contacts::BulkEditLabelsService
  MAX_CONTACTS = 100
  MAX_LABELS = 25

  def initialize(account:, ids:, labels:)
    @account = account
    @ids = ids
    @labels = labels.to_h
    @operation, @titles = @labels.first
  end

  def valid?
    valid_ids? && valid_labels?
  end

  def perform
    @ids.map { |id| update_contact(id) }
  end

  private

  def valid_ids?
    @ids.is_a?(Array) && @ids.size.between?(1, MAX_CONTACTS) &&
      @ids.all? { |id| id.is_a?(Integer) && id.positive? } && @ids.uniq.size == @ids.size
  end

  def valid_labels?
    return false unless @labels.size == 1 && %w[add remove].include?(@operation)
    return false unless @titles.is_a?(Array) && @titles.size.between?(1, MAX_LABELS)
    return false unless @titles.all? { |title| valid_title?(title) }

    @account.labels.where(title: @titles).count == @titles.uniq.size
  end

  def valid_title?(title)
    title.is_a?(String) && title.length.between?(1, 255)
  end

  def update_contact(id)
    Contact.transaction(requires_new: true) do
      contact = @account.contacts.lock.find(id)
      if @operation == 'add'
        contact.add_labels(@titles)
      else
        contact.update_labels(contact.label_list - @titles)
      end
      { id: id, status: 'updated' }
    end
  rescue ActiveRecord::RecordNotFound
    { id: id, status: 'unavailable' }
  rescue ActiveRecord::RecordInvalid
    { id: id, status: 'invalid' }
  end
end
