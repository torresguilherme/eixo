# Accepts the column names a Brazilian spreadsheet usually has. A name that is already a field
# or a custom attribute of the account keeps its meaning.
class DataImports::Csv::ColumnNames
  FIELDS = {
    'name' => ['nome', 'nome completo', 'contato', 'cliente'],
    'email' => %w[e-mail],
    'phone_number' => ['telefone', 'celular', 'whatsapp', 'fone', 'phone', 'phone number'],
    'identifier' => %w[identificador codigo],
    'company_name' => %w[empresa],
    'city' => %w[cidade],
    'labels' => %w[etiquetas]
  }.freeze

  # Returns the names in the same order, translated when that is not ambiguous.
  def self.translate(headers, reserved: [])
    taken = headers.dup
    headers.map do |header|
      field = field_for(header)
      next header if field.nil? || reserved.include?(header) || taken.include?(field)

      taken << field
      field
    end
  end

  def self.field_for(header)
    name = I18n.transliterate(header.strip.downcase)
    FIELDS.key?(name) ? name : FIELDS.find { |_field, names| names.include?(name) }&.first
  end
  private_class_method :field_for
end
