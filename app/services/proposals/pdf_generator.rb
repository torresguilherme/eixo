# Renders a proposal as a PDF for the public, shareable document. Uses Prawn's
# built-in fonts, which cover Latin-1, so accents (á, ã, ç) render correctly;
# characters outside that range are dropped instead of raising.
class Proposals::PdfGenerator
  ITEM_CELL_STYLE = { borders: [:bottom], border_color: 'eef0f3', padding: [6, 6] }.freeze

  def initialize(proposal)
    @proposal = proposal
  end

  def render
    pdf = Prawn::Document.new(page_size: 'A4', margin: 40)
    pdf.font_size 10
    header(pdf)
    client(pdf)
    items(pdf)
    totals(pdf)
    notes(pdf)
    footer(pdf)
    pdf.render
  end

  private

  def header(pdf)
    pdf.text safe(@proposal.account.name), size: 14, style: :bold
    pdf.move_down 4
    pdf.text safe(@proposal.title), size: 18, style: :bold
    pdf.move_down 2
    pdf.text I18n.t('proposals.preview.proposal', number: @proposal.number), size: 10, color: '6b7280'
    pdf.text I18n.t("proposals.preview.status.#{@proposal.status}"), size: 10, style: :bold
    if @proposal.valid_until.present?
      pdf.text I18n.t('proposals.preview.valid_until', date: I18n.l(@proposal.valid_until, format: :default)),
               size: 10, color: '6b7280'
    end
    separator(pdf)
  end

  def client(pdf)
    return if @proposal.contact.blank?

    section_title(pdf, I18n.t('proposals.preview.client'))
    pdf.text safe(@proposal.contact.name)
    pdf.text safe(@proposal.contact.email), color: '6b7280' if @proposal.contact.email.present?
    pdf.text safe(@proposal.contact.phone_number), color: '6b7280' if @proposal.contact.phone_number.present?
    pdf.move_down 12
  end

  def items(pdf)
    section_title(pdf, I18n.t('proposals.preview.items'))

    pdf.table(item_rows, header: true, width: pdf.bounds.width, cell_style: ITEM_CELL_STYLE) do |table|
      table.row(0).font_style = :bold
      table.row(0).background_color = 'f4f5f7'
      [1, 2, 3, 4].each { |column| table.column(column).align = :right }
    end

    pdf.move_down 12
  end

  def item_rows
    rows = [%i[description quantity unit_price discount total].map { |key| I18n.t("proposals.preview.columns.#{key}") }]
    @proposal.proposal_items.each do |item|
      rows << [item_cell(item), quantity(item.quantity), money(item.unit_price), money(item.discount), money(item.total)]
    end
    rows
  end

  def totals(pdf)
    rows = [[I18n.t('proposals.preview.subtotal'), money(@proposal.subtotal)]]
    rows << [I18n.t('proposals.preview.discount'), "- #{money(@proposal.discount_amount)}"] if @proposal.discount_amount.positive?
    rows << [I18n.t('proposals.preview.total'), money(@proposal.total)]

    pdf.table(rows, position: :right, width: 220, cell_style: { borders: [], padding: [3, 4] }) do |table|
      table.column(1).align = :right
      table.row(-1).font_style = :bold
    end

    pdf.move_down 12
  end

  def notes(pdf)
    block(pdf, I18n.t('proposals.preview.notes'), @proposal.notes) if @proposal.notes.present?
    block(pdf, I18n.t('proposals.preview.terms'), @proposal.terms) if @proposal.terms.present?
  end

  def footer(pdf)
    pdf.move_down 8
    pdf.stroke_horizontal_rule
    pdf.move_down 8
    pdf.text I18n.t('proposals.preview.footer', date: I18n.l(Time.current, format: :short), number: @proposal.number),
             size: 9, color: '9ca3af'
  end

  def block(pdf, title, body)
    section_title(pdf, title)
    pdf.text safe(body)
    pdf.move_down 12
  end

  def section_title(pdf, text)
    pdf.text text.upcase, size: 9, style: :bold, color: '6b7280'
    pdf.move_down 4
  end

  def separator(pdf)
    pdf.move_down 12
    pdf.stroke_horizontal_rule
    pdf.move_down 12
  end

  def item_cell(item)
    item.description.present? ? "#{safe(item.name)}\n#{safe(item.description)}" : safe(item.name)
  end

  def money(value)
    ActiveSupport::NumberHelper.number_to_currency(value.to_d, unit: @proposal.currency_unit)
  end

  # "1" or "2,5" in pt-BR instead of "1.0": same locale rules as the money.
  def quantity(value)
    ActiveSupport::NumberHelper.number_to_rounded(value.to_d, precision: 3, strip_insignificant_zeros: true)
  end

  # Prawn's built-in fonts only support Latin-1; drop anything outside it.
  def safe(text)
    text.to_s.each_char.select { |char| char.ord <= 0xFF }.join
  end
end
