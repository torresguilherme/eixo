# How the reply checks read a text: sentence by sentence and clause by clause,
# and what counts as written by the company. Needs @sources.
module AiAgents::Guard::Statements
  NEGATED = /\b(?:nao|nunca|nem|ainda nao|sem)\b/
  # What in a company text takes the thing away ("sem burocracia" does not).
  DENIED = /\b(?:nao|nunca|nem)\b|\bsem (?:descont|garanti|troca|brinde|estoque)/
  # Denies nothing about what follows: "não se preocupe, o pagamento caiu".
  COURTESY = /\bnao (?:se preocupe|precisa se preocupar|tem problema|ha problema)(?: que)?\b/
  WAITING = /\b(?:assim que|quando|depois (?:que|de)|apos|se|caso|para que|ate que)\b/
  # How people shorten these words in chat.
  SHORT = { 'pgto' => 'pagamento', 'pagto' => 'pagamento', 'vc' => 'voce', 'vcs' => 'voces', 'ta' => 'esta', 'tao' => 'estao', 'td' => 'tudo',
            'pgo' => 'pago', 'pro' => 'para o', 'pra' => 'para', 'confirmadissimo' => 'confirmado' }.freeze
  # A statement with a question mark at the end: "recebemos direitinho, viu?"
  TAG = /,? (?:viu|ta|ok|hein|tabom|beleza|blz) ?\?\z/
  # Leaving it to the team, or saying it is not known.
  DEFERRED = /\b(?:equipe|time|verific\w*|consult\w*|confirmar(?:em)?|confira|nao (?:sei|tenho|temos|encontrei|consigo|posso))\b/

  # Takes back what was asked just before ("deixa, me fala só se tem certificado").
  WITHDRAWN = /\A(?:ah? |nao )?(?:deixa|esquece)(?: (?:pra la|para la|isso|quieto))?\s*(?:[,.!]|\z)/

  # Normalized, with the chat shortenings written out.
  def self.expand(text)
    AiAgents::TextMatch.normalize_keeping_marks(text).gsub(/\b\w+\b/) { |word| SHORT.fetch(word, word) }
  end

  private

  # Each message is a line: only what comes from the last withdrawal on.
  def standing(text)
    lines = text.lines
    from = lines.rindex { |line| AiAgents::TextMatch.normalize_keeping_marks(line).match?(WITHDRAWN) }
    lines[(from || 0)..].join
  end

  def supported?(proof)
    statements.any? { |text| text.match?(proof) && (!text.match?(DENIED) || text[proof].match?(DENIED)) }
  end

  # What the company states, without the ready-made rules and without lines that
  # only send the subject to the team ("Se pedirem desconto, passe para a equipe").
  def statements
    @statements ||= begin
      texts = @sources.flat_map { |source| [(source.title if source.kind == 'document'), *source.text.to_s.split(/[.!;\n]/)] }
      lines = texts.compact.map { |text| text.strip.delete_prefix('- ') }
      lines.reject { |text| ready_rule?(text) }.map { |text| AiAgents::TextMatch.normalize_keeping_marks(text) }.grep_v(/\bequipe\b/)
    end
  end

  def ready_rule?(text)
    text.present? && AiAgents::Rules::RULES.values.any? { |rule| rule.include?(text) }
  end

  def sentences(reply)
    reply.to_s.split(/(?<=[.!?\n])\s+/).map do |text|
      AiAgents::TextMatch.normalize_keeping_marks(text).sub(TAG, '.').gsub(/\b\w+\b/) { |word| SHORT.fetch(word, word) }.gsub(COURTESY, '')
    end.compact_blank
  end

  def clauses(sentence)
    sentence.split(/[,;:]|\bmas\b/).map(&:strip).compact_blank
  end
end
