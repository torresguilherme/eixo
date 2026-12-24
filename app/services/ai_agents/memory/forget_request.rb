# "Apaga meu telefone daí": finds, without the model, what the customer asked to forget and
# the values it covers in what they wrote before. The model may miss the request, and it only
# reports the facts it keeps; a phone, a document or a measure is none of them.
#
# Reads the request (a verb of erasing next to the kind of data) and then the earlier
# messages for data of that kind. Correcting ("errei, é outro") is not erasing.
class AiAgents::Memory::ForgetRequest
  VERB = /\b(?:apag(?:a|ar|ue|uem)|exclu(?:i|ir|a|am)|delet(?:a|ar|e|em)|remov(?:e|er|a|am)|esque(?:ce|ca|cam|cer)|desconsider(?:a|ar|e|em)|
             tir(?:a|ar|e|em)|nao (?:quero que )?(?:voces? )?(?:guard|us|salv|armazen)\w+)\b/x
  KINDS = {
    phone: /\b(?:telefones?|fone|zap|whats\w*|celular|numeros?|contatos?)\b/,
    email: /\be-? ?mails?\b/,
    document: /\b(?:cpf|cnpj|rg|documentos?)\b/,
    name: /\bnomes?\b/,
    place: /\b(?:cidade|enderecos?|bairro|cep|onde (?:eu )?moro)\b/,
    measure: /\b(?:medidas?|tamanho|metragem|peso|altura|largura)\b/
  }.freeze
  EVERYTHING = /\b(?:meus|os|todos os) dados\b|\bminhas informacoes\b|\btudo (?:sobre mim|o que eu|que eu|meu)\b/
  # The kind of data comes right after the verb, or just before it ("meu zap, apaga").
  NEAR = 45
  KEYS = { name: 'name', email: 'email', place: 'city' }.freeze

  EMAIL = /[\w.+-]+@[\w-]+(?:\.[\w-]+)+/
  DOCUMENT = %r{\b\d{3}\.?\d{3}\.?\d{3}-?\d{2}\b|\b\d{2}\.?\d{3}\.?\d{3}/?\d{4}-?\d{2}\b}
  STREET = /\b(?:rua|avenida|av\.?|travessa|alameda|pra[cç]a|rodovia)\s[^,\n.]{2,60}(?:,\s*(?:n[ºo.]*\s*)?\d+)?|\b\d{5}-?\d{3}\b/i
  MEASURE = /\b\d+(?:[.,]\d+)?\s?(?:mm|cm|m2|m²|m|metros?|kg|quilos?)\b(?:\s?x\s?\d+(?:[.,]\d+)?\s?(?:cm|m|metros?)?)?/i
  WORD = /[\p{L}'-]+/
  INTRODUCED = /me chamo|meu nome (?:é|eh|e)|(?:aqui (?:é|eh|e)|sou) (?:o |a )?/i
  OWN_NAME = /\b(?:#{INTRODUCED})\s*(#{WORD}(?:\s\p{Lu}#{WORD})*|#{WORD}\s#{WORD}(?=\s*(?:[,.!\n]|\z)))/i
  OTHER_NAME = /\b(?:(?:se )?chama(?:-se)?|nome d\w+ (?:é|eh|e)|(?:é|eh) [oa])\s+(?:o |a )?(\p{Lu}#{WORD}(?:\s\p{Lu}#{WORD})*)/
  SOMEONE_ELSE = /\bnome d(?:ele|ela|o|a|eles|elas)\b/

  # text: the messages being answered; earlier: what the customer wrote before them.
  def initialize(text, earlier:)
    @text = AiAgents::TextMatch.normalize_keeping_marks(text)
    @earlier = earlier.join("\n")
  end

  def any?
    kinds.any?
  end

  # Fact keys to erase, besides the values.
  def keys
    kinds.filter_map { |kind| KEYS[kind] unless kind == :name && @text.match?(SOMEONE_ELSE) }
  end

  def values
    kinds.flat_map { |kind| send("#{kind}_values") }.map { |value| value.to_s.strip }.compact_blank.uniq
  end

  private

  def kinds
    @kinds ||= begin
      around = @text.to_enum(:scan, VERB).flat_map do
        match = Regexp.last_match
        [match.post_match[0, NEAR], match.pre_match.split(/[.!?\n]/).last.to_s.last(NEAR / 2)]
      end
      around.any? { |part| part.match?(EVERYTHING) } ? KINDS.keys : KINDS.select { |_, words| around.any? { |part| part.match?(words) } }.keys
    end
  end

  def phone_values
    numbers.grep_v(/\A#{DOCUMENT}\z/o)
  end

  def numbers
    @earlier.scan(AiAgents::Memory::Forgotten::NUMBER)
  end

  def email_values
    @earlier.scan(EMAIL)
  end

  def document_values
    @earlier.scan(DOCUMENT)
  end

  def measure_values
    @earlier.scan(MEASURE)
  end

  def place_values
    @earlier.scan(STREET) + AiAgents::Places.in(@earlier) + AiAgents::Places.typed(@earlier)
  end

  # Each part of the name too: "Jorge Lemos" is called Jorge.
  def name_values
    names = @earlier.scan(@text.match?(SOMEONE_ELSE) ? OTHER_NAME : OWN_NAME).flatten
    names.flat_map { |name| [name, *name.split.select { |part| part.length > 2 }] }
  end
end
