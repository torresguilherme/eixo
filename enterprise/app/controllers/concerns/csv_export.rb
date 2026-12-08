module Concerns::CsvExport
  extend ActiveSupport::Concern

  private

  # Streams a collection rendered by a `.csv.erb` template as a downloadable
  # attachment. `filename` is given without the `.csv` extension.
  def generate_csv(filename, template)
    response.headers['Content-Type'] = 'text/csv; charset=utf-8'
    response.headers['Content-Disposition'] = "attachment; filename=#{filename}.csv"
    render layout: false, template: template, formats: [:csv]
  end
end
