# CSV files are opened in a spreadsheet, which reads them by the rules of the person's country:
# in Brazil the columns are separated by semicolons and "12.50" would turn into a date.
module SpreadsheetFormat
  BRAZILIAN = 'pt_BR'.freeze

  def self.separator(locale = I18n.locale)
    locale.to_s == BRAZILIAN ? ';' : ','
  end

  def self.decimal(value, locale = I18n.locale)
    text = format('%.2f', value)
    locale.to_s == BRAZILIAN ? text.tr('.', ',') : text
  end
end
