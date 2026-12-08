require 'administrate/field/string'

# Account#support_email falls back to the installation default sender
# (MAILER_SENDER_EMAIL / GlobalConfig) when the stored column is blank. The
# console must edit the stored value, not that fallback: prefilling the form
# with the fallback would silently pin the installation default onto every
# account the operator saves, even when they only changed the status or locale.
# The custom form partial reads the raw column to avoid that.
class SupportEmailField < Administrate::Field::String
  def to_partial_path
    return '/fields/support_email_field/form' if page == :form

    '/fields/string/show'
  end
end
