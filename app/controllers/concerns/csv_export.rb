module CsvExport
  extend ActiveSupport::Concern

  private

  # Streams a collection rendered by a `.csv.erb` template as a downloadable
  # attachment. `filename` is given without the `.csv` extension.
  def generate_csv(filename, template)
    content = render_to_string(layout: false, template: template, formats: [:csv])
    # The mark at the start makes Excel read the accents.
    send_data "\uFEFF#{content}", type: 'text/csv; charset=utf-8', filename: "#{filename}.csv"
  end
end
