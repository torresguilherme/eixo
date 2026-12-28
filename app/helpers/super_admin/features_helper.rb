module SuperAdmin::FeaturesHelper
  def self.available_features
    features = YAML.load(ERB.new(Rails.root.join('app/helpers/super_admin/features.yml').read).result).with_indifferent_access
    features.each { |key, attrs| localize(attrs, key) }
    features
  end

  def self.plan_details
    plan = ChatwootHub.pricing_plan
    plan_name = ERB::Util.html_escape(plan.titleize)

    if plan == 'premium'
      quantity = ERB::Util.html_escape(ChatwootHub.pricing_plan_quantity)
      I18n.t('super_admin.settings.plan_details.agents', plan: plan_name, quantity: quantity)
    else
      I18n.t('super_admin.settings.plan_details.edition', plan: plan_name)
    end
  end

  # features.yml keeps the structural attributes (key, icon, config_key, enabled);
  # the user-facing name and description live in the locale files so the settings
  # screen follows the console language instead of shipping English copy.
  def self.localize(attrs, key)
    %w[name description].each do |attribute|
      attrs[attribute] = I18n.t(
        "super_admin.features.items.#{key}.#{attribute}",
        default: attrs[attribute].presence || key.humanize
      )
    end
  end
  private_class_method :localize
end
