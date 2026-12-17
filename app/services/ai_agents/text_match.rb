# Accent- and case-insensitive text comparisons used by the memory and the
# reply checks ("São Paulo" == "sao paulo"; "Guilherme" appears in
# "meu nome é guilherme torres").
module AiAgents::TextMatch
  module_function

  def normalize(text)
    text.to_s.unicode_normalize(:nfkd).gsub(/\p{Mn}/, '').downcase.gsub(/[^a-z0-9]+/, ' ').strip
  end

  # Lower case without accents, punctuation kept (for phrase patterns).
  def normalize_keeping_marks(text)
    text.to_s.unicode_normalize(:nfkd).gsub(/\p{Mn}/, '').downcase.squish
  end

  def tokens(text)
    normalize(text).split
  end

  # Whether all words of `needle`, in order, appear in `haystack`.
  def contains?(haystack, needle)
    needle_norm = normalize(needle)
    return false if needle_norm.blank?

    " #{normalize(haystack)} ".include?(" #{needle_norm} ")
  end

  def same?(left, right)
    normalize(left) == normalize(right)
  end

  # Word overlap (Jaccard), from 0.0 to 1.0.
  def similarity(left, right)
    a = tokens(left).to_set
    b = tokens(right).to_set
    return 0.0 if a.empty? || b.empty?

    (a & b).size.to_f / (a | b).size
  end
end
