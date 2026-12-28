# PDF: text per page. A PDF with no extractable text (a scanned document, only
# images) is refused with `scanned_pdf`, so the administrator sees why instead
# of the agent quietly knowing nothing. No OCR: the EIXO does not read images.
# Encrypted or corrupt files are refused; nothing is executed and no font or
# object inside the file is followed outside it.
require 'pdf-reader'

class AiAgents::Knowledge::Extractor::Pdf < AiAgents::Knowledge::Extractor::Base
  # Below this many non-space characters over the whole document, it is a scan.
  MIN_CHARACTERS = 20

  def call
    reader = open_reader
    passages = read_pages(reader)
    unsupported('scanned_pdf') if passages.sum { |passage| passage.text.length } < MIN_CHARACTERS

    AiAgents::Knowledge::Extraction.new(passages: cap_characters(passages), page_count: page_count(reader))
  end

  private

  def open_reader
    PDF::Reader.new(@file_path)
  rescue PDF::Reader::EncryptedPDFError
    unsupported('encrypted_pdf')
  rescue PDF::Reader::MalformedPDFError, PDF::Reader::UnsupportedFeatureError, ArgumentError
    unsupported('corrupt_file')
  end

  def read_pages(reader)
    passages = []
    reader.pages.first(AiAgents::Knowledge::Limits::MAX_PAGES).each_with_index do |page, index|
      text = safe_text(page)
      next if text.blank?

      passages << AiAgents::Knowledge::Extraction::Passage.new(text: text, page: index + 1)
      break if passages.sum { |passage| passage.text.length } >= AiAgents::Knowledge::Limits::MAX_CHARACTERS
    end
    passages
  rescue PDF::Reader::MalformedPDFError, PDF::Reader::UnsupportedFeatureError
    unsupported('corrupt_file')
  end

  # One broken page (a malformed content stream) must not lose the whole file:
  # its text is skipped and the rest is kept.
  def safe_text(page)
    page.text.to_s.gsub(/[ \t]+$/, '')
  rescue StandardError
    ''
  end

  def page_count(reader)
    reader.page_count
  rescue StandardError
    nil
  end
end
