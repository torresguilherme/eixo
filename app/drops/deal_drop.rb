# Exposes a deal to a Salesbot message template as `{{deal.<field>}}`. Deal custom attributes
# are reached through `custom_attribute`, mirroring ContactDrop, so a flow can read a value
# captured in an earlier step (for example `{{deal.custom_attribute.budget}}`).
class DealDrop < BaseDrop
  def name
    @obj.try(:name)
  end

  def value
    @obj.try(:value)
  end

  def currency
    @obj.try(:currency)
  end

  def status
    @obj.try(:status)
  end

  def custom_attribute
    custom_attributes = @obj.try(:custom_attributes) || {}
    custom_attributes.transform_keys(&:to_s)
  end
end
