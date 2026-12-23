# Turns what people type in a spreadsheet into +<country><number>. Without the "+", a Brazilian
# account means a Brazilian number: "81999990000" read as is would be a number in Japan (+81).
class DataImports::Csv::PhoneNumber
  BRAZIL = '55'.freeze
  # Area code (never with a zero) and a mobile with 9 digits or a landline with 8.
  BRAZILIAN_NUMBER = /\A[1-9]{2}(9\d{8}|[2-5]\d{7})\z/

  def self.normalize(value, account)
    text = value.to_s.strip.delete_prefix("'")
    return if text.blank?
    # Letters or anything else are left for the contact validation to refuse.
    return text.start_with?('+') ? text : "+#{text}" unless text.match?(/\A\+?[\d\s().-]+\z/)

    digits = text.gsub(/\D/, '')
    return "+#{digits}" if text.start_with?('+') || !account.locale_pt_BR?

    brazilian(digits.delete_prefix('0'))
  end

  def self.brazilian(digits)
    return "+#{BRAZIL}#{digits}" if digits.match?(BRAZILIAN_NUMBER)
    return "+#{digits}" if digits.start_with?(BRAZIL) && digits.delete_prefix(BRAZIL).match?(BRAZILIAN_NUMBER)

    raise CustomExceptions::DataImport::InvalidCsvError, I18n.t('errors.data_import.csv.phone_unclear')
  end
  private_class_method :brazilian
end
