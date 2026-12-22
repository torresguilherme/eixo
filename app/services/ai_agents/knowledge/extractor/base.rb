# Shared steps of the format readers: they are given a file path and return an
# AiAgents::Knowledge::Extraction. They read data only; a document is never an
# instruction and nothing in it is ever executed.
class AiAgents::Knowledge::Extractor::Base
  def initialize(file_path:, filename: nil)
    @file_path = file_path
    @filename = filename.to_s
  end

  def call
    raise NotImplementedError
  end

  protected

  # Raises the refusal the screen shows for this file. Kept on the base class
  # so every reader reports failures the same way.
  def unsupported(code, detail: nil)
    message = [code, detail].compact.join(AiAgents::Knowledge::UnsupportedFileError::SEPARATOR)
    raise AiAgents::Knowledge::UnsupportedFileError, message
  end

  # Reads a text file as UTF-8, honoring a byte-order mark, and falling back to
  # Windows-1252 (which maps every byte and is what Brazilian spreadsheet
  # exports usually use when they are not UTF-8). No external detection gem:
  # the two encodings cover the supported sources, and an invalid byte sequence
  # in either is replaced rather than lost.
  def read_text(path = @file_path)
    raw = File.binread(path)
    raw = raw.delete_prefix("\xEF\xBB\xBF".b) if raw.start_with?("\xEF\xBB\xBF".b)
    utf8 = raw.dup.force_encoding(Encoding::UTF_8)
    return utf8 if utf8.valid_encoding?

    raw.force_encoding(Encoding::Windows_1252).encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
  end

  # The full text in the file, capped at the extraction budget. The reader must
  # still stop early on its own (pages, rows), but this is the last guard.
  def cap_characters(passages)
    budget = AiAgents::Knowledge::Limits::MAX_CHARACTERS
    used = 0
    kept = []
    passages.each do |passage|
      remaining = budget - used
      break if remaining <= 0

      text = passage.text.to_s
      if text.length > remaining
        kept << AiAgents::Knowledge::Extraction::Passage.new(text: text[0, remaining], page: passage.page)
        break
      end
      kept << passage
      used += text.length
    end
    kept
  end
end
