# Accent- and case-insensitive text comparisons used by the memory and the
# reply checks ("São Paulo" == "sao paulo"; "Guilherme" appears in
# "meu nome é guilherme torres").
module AiAgents::TextMatch
  # Words that carry no information about the company (articles,
  # prepositions, pronouns, "aqui"). Left out when measuring how much of a
  # statement a source supports: "aqui do Cambuí" is supported by an address
  # in Cambuí. Normalized (no accents).
  FUNCTION_WORDS = %w[
    a o as os um uma uns umas de da do das dos em na no nas nos num numa por pela pelo pelas pelos para pra pro com sem
    e ou mas que se ao aos sim nao ja ate mais muito bem aqui ali la ai isso isto esse essa este esta aquele aquela
    nosso nossa nossos nossas seu sua seus suas voce voces gente tambem so como quando onde
  ].to_set.freeze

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

  # Tokens without FUNCTION_WORDS.
  def content_tokens(text)
    tokens(text).reject { |word| FUNCTION_WORDS.include?(word) }
  end

  # Portuguese plurals back to the singular: "sessões" -> "sessao", "aluguéis" -> "aluguel",
  # "kits" -> "kit".
  # Normalized words only.
  def singular(word)
    case word
    when /(?:oe|ae)s\z/ then "#{word[0..-4]}ao"
    when /[aeou]is\z/ then "#{word[0..-3]}l"
    when /ns\z/ then "#{word[0..-3]}m"
    when /[rz]es\z/ then word[0..-3]
    else word.length > 3 ? word.sub(/(?<=[aeioubcdfgklmprt])s\z/, '') : word
    end
  end

  # Content words in the singular, cut to their first letters: "entregamos" and "entrega" share one.
  def stems(text, size: 5)
    content_tokens(text).map { |word| singular(word)[0, size] }.uniq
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
