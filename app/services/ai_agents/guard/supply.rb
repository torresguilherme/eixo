# Checks what the reply says the company has and when it arrives: stock, goods it
# sells and a delivery "today" or "tomorrow". Numbers of days are checked in
# AiAgents::Guard::Grounding.
#
# Codes: availability_mismatch, unverified_claim, unverified_deadline.
class AiAgents::Guard::Supply
  include AiAgents::Guard::Statements

  STOCK = Regexp.union(/\b(?:em estoque|pronta entrega|disponive(?:l|is) (?:em|para) (?:estoque|entrega|retirada))\b/,
                       /\btem(?:os)? sim\b|\btem(?:os)?\b.{0,20}\b(?:de sobra|bastante|sobrando)\b|\bna prateleira\b|\bacab(?:ou|aram) de chegar\b/,
                       /\b(?:restam?|sobraram?|ultimas?)\b.{0,12}\bunidades?\b/)
  # "Temos sim!" answers whether the company carries something, not how many are left.
  CARRIES = /\btem(?:os)? sim\b/
  SELLS = /\b(?:vendemos|fabricamos|alugamos|trabalhamos com)\s+(.{3,60})/
  SOON = /\b(?:entreg\w+|cheg\w+|envi\w+|despach\w+|instal\w+|tecnico|pronto|pronta)\b.{0,40}\b(ainda hoje|hoje|amanha|meia hora)\b/
  # "A equipe vai te ligar amanhã": nobody of the team said so.
  CALLBACK = /\b(?:ligar?|ligam|telefon\w+|entr\w+\sem\scontato|retorn\w+|cham\w+|visit\w+)\b.{0,30}
              \b(?:hoje|amanha|em\s(?:alguns|poucos|\d+)\sminutos)\b/x
  UNSURE = /\b(?:confirm\w*|verific\w*|nao|se)\b/
  SOON_IN_TEXT = { 'hoje' => /hoje|mesmo dia/, 'ainda hoje' => /hoje|mesmo dia/, 'amanha' => /amanha|dia seguinte|\b1 dia\b|24 ?h/,
                   'meia hora' => /meia hora|30 min/ }.freeze

  def initialize(sources:, customer_text:)
    @sources = sources.values
    @customer_text = customer_text.to_s
  end

  def codes(reply)
    stated = sentences(reply).grep_v(DEFERRED)
    parts = stated.flat_map { |sentence| clauses(sentence) }
    { 'unverified_claim' => parts.any? { |clause| sells_unknown?(clause) },
      'unverified_deadline' => parts.any? { |clause| soon?(clause) } || calls_back?(reply),
      'availability_mismatch' => !stocks_ok?(stated) }.compact_blank.keys
  end

  private

  def calls_back?(reply)
    sentences(reply).any? { |sentence| !sentence.end_with?('?') && sentence.match?(CALLBACK) && !sentence.match?(UNSURE) }
  end

  def soon?(clause)
    word = clause[SOON, 1]
    word.present? && !idle?(clause) && !supported?(SOON_IN_TEXT[word])
  end

  # "Vendemos lustres" when nothing the company wrote mentions them.
  def sells_unknown?(clause)
    goods = clause[SELLS, 1]
    return false if goods.nil? || idle?(clause)

    stems = stems_of(goods)
    stems.any? && stems.none? { |stem| company_text.include?(stem) }
  end

  # Asks or denies: states nothing the company has to deliver.
  def idle?(clause)
    clause.end_with?('?') || clause.match?(NEGATED)
  end

  def company_text
    @company_text ||= AiAgents::TextMatch.normalize(@sources.map(&:text).join(' '))
  end

  # "Ela está em estoque" is about the product the sentence before it named.
  def stocks_ok?(stated)
    subject = []
    stated.all? do |sentence|
      subject = mentions.called(sentence).presence || subject
      idle?(sentence) || !sentence.match?(STOCK) || stock_ok?(sentence, subject)
    end
  end

  # The product the sentence (or the one before it), or else the customer, names has to be available;
  # with no known product, the company's texts have to say so.
  def stock_ok?(sentence, subject)
    products = subject.presence || mentions.products(@customer_text)
    products.empty? ? ready_goods? || carried?(sentence) : products.all?(&:available) && counts_ok?(sentence, products)
  end

  # Only a text about the whole company: the stock of one product says nothing of another.
  def ready_goods?
    texts = @sources.reject { |source| source.kind == 'catalog' }.map { |source| AiAgents::TextMatch.normalize_keeping_marks(source.text) }
    texts.any? { |text| text.match?(/em estoque|pronta entrega/) && !text.match?(DENIED) }
  end

  # The customer asked for a kind of goods ("tem tomada?") and an available product is one:
  # every word of the question has to be in its name, so "tomada vermelha" is not enough.
  def carried?(sentence)
    return false if sentence.gsub(CARRIES, '').match?(STOCK) || !sentence.match?(CARRIES)

    asked = stems_of(@customer_text)
    asked.any? && (written?(asked) || in_stock?(asked))
  end

  def in_stock?(asked)
    @sources.any? { |source| source.kind == 'catalog' && source.available && (asked - stems_of(source.name)).empty? }
  end

  # "Tem freio a disco?": a line of the company's own texts says so.
  def written?(asked)
    statements.any? { |text| !text.match?(DENIED) && (asked - stems_of(text)).empty? }
  end

  def stems_of(text)
    AiAgents::TextMatch.content_tokens(text).select { |word| word.length > 3 }.map { |word| word[0, 5] }
  end

  def mentions
    @mentions ||= AiAgents::Guard::Mentions.new(@sources.select { |source| source.kind == 'catalog' })
  end

  def counts_ok?(sentence, products)
    (sentence.scan(/\b(\d+) unidades?\b/).flatten - products.flat_map { |product| product.text.to_s.scan(/\d+/) }).empty?
  end
end
