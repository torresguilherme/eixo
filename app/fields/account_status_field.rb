require 'administrate/field/select'

class AccountStatusField < Administrate::Field::Select
  def to_partial_path
    return '/fields/account_status_field/form' if page == :form

    "/fields/select/#{page}"
  end

  # The form select rendered "Active"/"Suspended" in the console; translate the
  # labels while keeping the stored token as the option value.
  def selectable_options
    super.map do |option|
      label, value = option.is_a?(Array) ? option : [option, option]
      [I18n.t("super_admin.field_values.status.#{value}", default: label), value]
    end
  end

  def suspension_category_options
    Account::SUSPENSION_CATEGORIES.map do |category|
      [I18n.t("super_admin.account_suspension.categories.#{category}"), category]
    end
  end

  def latest_suspension
    resource.suspension_history.last || {}
  end

  def original_status
    resource.status_in_database || resource.status
  end
end
