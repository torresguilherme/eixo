# Enforces the emoji setting on every automated message (replies, handover,
# fallbacks), whatever the model did:
#
#   never     -> removes every emoji
#   moderate  -> keeps at most MODERATE_LIMIT emojis per message
#   natural   -> leaves the text as it is
#
# Works on grapheme clusters, so a composed emoji (family, flag, skin tone,
# keycap) is one unit, and a keycap keeps its digit ("1️⃣" -> "1"). Links are
# never touched, and ©, ® and ™ are kept as ordinary characters.
module AiAgents::EmojiFilter
  MODES = %w[never moderate natural].freeze
  MODERATE_LIMIT = 2
  KEEP = ["\u00A9", "\u00AE", "\u2122"].freeze
  EMOJI = /[\p{Extended_Pictographic}\u{1F1E6}-\u{1F1FF}]/
  # Pieces of a composed emoji that make no sense on their own.
  JOINERS = /[\u{FE0E}\u{FE0F}\u{200D}\u{20E3}\u{1F3FB}-\u{1F3FF}\u{E0020}-\u{E007F}]/
  URL = %r{(?:https?://|www\.)\S+}i

  module_function

  def apply(text, mode)
    return text if text.blank? || mode.to_s == 'natural'

    budget = { left: mode.to_s == 'moderate' ? MODERATE_LIMIT : 0 }
    pieces = text.to_s.split(/(#{URL})/o).map.with_index do |piece, index|
      index.odd? ? piece : filter(piece, budget) # odd pieces are links
    end
    tidy(pieces.join)
  end

  def filter(piece, budget)
    piece.each_grapheme_cluster.map do |cluster|
      next cluster unless emoji?(cluster)

      budget[:left] -= 1
      budget[:left].negative? ? leftover(cluster) : cluster
    end.join
  end

  def emoji?(cluster)
    return false if KEEP.include?(cluster)

    cluster.match?(EMOJI) || (cluster.match?(JOINERS) && cluster.gsub(JOINERS, '').match?(/\A[0-9#*]\z/))
  end

  # What remains of a removed emoji: the digit of a keycap, nothing otherwise.
  def leftover(cluster)
    rest = cluster.gsub(JOINERS, '')
    rest.match?(/\A[0-9#*]\z/) ? rest : ''
  end

  # Removing emojis can leave double spaces or a space before punctuation.
  def tidy(text)
    text.gsub(/[ \t]{2,}/, ' ').gsub(/ +([,.;:!?)])/, '\1').gsub(/[ \t]+$/, '').gsub(/^[ \t]+/, '').strip
  end
end
