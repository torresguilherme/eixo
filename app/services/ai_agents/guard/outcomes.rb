# Checks what the reply says has already happened. The agent executes nothing and sees no
# order, payment or booking, so by default it cannot know that something was done: instead
# of listing forbidden sentences, this refuses every completed event about the customer's
# business, whatever the verb, and allows the few things the agent really does (it read,
# understood, noted, found in the list) and what the company itself wrote.
#
# Read clause by clause: a question, a denial, a condition ("assim que", "depois que") or
# leaving it to the team states no event. Text rules cannot understand every wording;
# they are the last layer, after permissions and facts, never the only one.
#
# Code: action_claim.
class AiAgents::Guard::Outcomes
  include AiAgents::Guard::Statements

  # The customer's business, which only the team can move.
  MATTER = '(?:pedido|compra|reserva|horario|vaga|visita|agendamento|estorno|reembolso|devolucao|troca|cancelamento|pagamento|nota|cadastro|' \
           'solicitacao|encomenda|entrega|boleto|orcamento|contrato|proposta|produto|mercadoria|chamado|desconto|condicao|valor|pix|dinheiro|' \
           'parcelamento|garantia|instalacao|servico|conta|debito|divida|credito|protocolo)s?'.freeze

  # What the agent may say it did.
  DID = %w[
    entendi compreendi vi anotei encontrei achei localizei notei percebi pensei falei mencionei expliquei citei informei
    errei equivoquei enganei esqueci confundi gostei li recebi fiquei perguntei respondi mandei enviei disse sei hei
  ].freeze
  # Looking something up is only true of its own information.
  LOOKED = /\b(?:verifiquei|conferi|consultei|chequei|olhei)\b(?!.{0,30}\b(?:lista|catalogo|site|informac\w+|tabela)\b)/
  # Past tense that ends like the future ("separei" is not "separarei").
  PAST_IN_REI = /\A(?:sepa|prepa|repa|compa|pa|libe|conside|espe|ge|reti|ti|vi|encont|compra|most|ent|regist|cadast|alte|ret|integ|ope|ass?egu)rei\z/
  IRREGULAR = /\b(?:fiz|refiz|dei|pus|trouxe|consegui|resolvi|defini|pedi|conclui|emiti|transferi|garanti|abri|adquiri|corrigi|dividi|reduzi|
                 fizemos|demos|pusemos|conseguimos)\b/x
  # Without accents "inclui" is also the present ("o kit inclui refrigerante"): only when it
  # is about the customer's own business.
  INCLUDED = /\b(?:eu|ja) inclui\b|\binclui (?:voce|isso|seu|sua)\b|\binclui\b.{0,30}\b(?:no|na) (?:seu|sua|pedido|cadastro|contrato|orcamento)\b/
  # Correcting what the customer said of themselves is the agent's own memory.
  CORRECTED_NOTE = /\bcorrigi\b.{0,15}\b(?:nome|e-?mail|cidade|anotacao)\b/
  # The agent taking back something it said: "o valor que passei antes estava errado".
  INFORMATION = '(?:valor|preco|informacao|prazo|horario|dado|endereco|resposta|total)'.freeze
  GAVE = '(?:passei|dei|informei|falei|disse|mandei|escrevi|citei)'.freeze
  TAKEN_BACK = Regexp.union(
    /\b#{INFORMATION}\b(?: anterior)? que (?:eu )?(?:te |lhe |ja |tinha )*#{GAVE}(?: antes| anteriormente| agora ha pouco)?\b/,
    /\b#{GAVE} (?:o |a |um |uma )?#{INFORMATION} (?:errad|incorret|desatualizad|antig)[oa]\b/
  )
  FORGOT = /\b(?:ja |foi |foram )*(?:apaguei|apagad[oa]s?|removi|removid[oa]s?|exclui|excluid[oa]s?|tirei|desconsiderei|desconsiderad[oa]s?)\b/
  I_DID = Regexp.union(LOOKED, IRREGULAR, INCLUDED)
  STATES_NOTHING = Regexp.union(NEGATED, WAITING)
  WE_DID = /\bja\b(?: \w+){0,2} \w+(?:amos|emos|imos)\b/
  # Done for this customer even without "já": "estornamos o valor no seu cartão".
  WE_MOVED = /\b(?:estorn|reembols|cancel|liber|confirm|aprov|reserv|separ|agend|registr|receb|autoriz|process|emit|fech|devolv)(?:amos|emos|imos)\b/
  # What the customer told, not what the agent states.
  TOLD = /\bque (?:voce|o senhor|a senhora) (?:ja )?\w+|\bvoce (?:ja )?\w+/
  # The customer's own account, or what a text says: "a condição que o mecânico mencionou".
  RETOLD = /\bque (?:o |a )?\w+ (?:mencionou|disse|falou|comentou)\b|\besta(?:o)? (?:informad|escrit|descrit)[oa]s?\b/
  HEARD = Regexp.union(TOLD, RETOLD)
  # Seen in a record the agent does not have.
  RECORDED = /\b#{MATTER}\b.{0,15}\bconstam?\b|\bconsta\b.{0,20}\b#{MATTER}\b/
  WE_DO = /\b(?:vamos|temos|somos|estamos|podemos|queremos|devemos|sabemos|atendemos|trabalhamos|entregamos|vendemos|oferecemos|fazemos)\b/

  OWNED = /\b(?:seu|sua|teu|tua|seus|suas|#{MATTER}|para voce|isso|tudo)\b/
  DONE = '(?:\w{2,}(?:ad|id)[oa]s?|feit[oa]s?|pag[oa]s?|cert[oa]s?|certinh[oa]s?|pront[oa]s?|prontinh[oa]s?|entregue|aceit[oa]s?|abert[oa]s?|' \
         'ok|a caminho|na rota|no sistema|na conta|em maos)'.freeze
  BEING = '(?:esta|estao|foi|foram|ficou|ficaram|ja|segue|consta|constam|deixo|deixamos|anda|saiu)'.freeze
  STATE = /\b#{BEING}\b(?: \w+){0,3} #{DONE}\b/
  # "Pode considerar sua compra confirmada", "pode contar com a vaga".
  REASSURED = Regexp.union(
    /\bpode (?:ja )?(?:considerar|contar com|comemorar|dar como|dar por)\b/,
    /\b(?:pode ficar|fique|fica) (?:tranquil|sossegad|despreocupad|em paz)\w*.{0,20}\b(?:que|pois|porque)\b.{0,15}\bja\b/,
    /\b(?:de?[iu]|dado|dada) baixa\b/,
    /\btudo (?:cert\w+|ok|resolvido|pronto|acertado)\b.{0,10}\b(?:seu|sua|#{MATTER})\b/
  )
  # Someone or something else did it, which the agent cannot see.
  OTHERS = '(?:equipe|gerente|financeiro|tecnico|entregador|motoboy|sistema|banco|setor|pessoal|patrao|dono|dona|chefe|vendedora?|loja|gente)'.freeze
  PAST = '(?:\w{3,}ou|\w{3,}eu|\w{2,}iu|fez|deu|disse|pos|\w{3,}(?:aram|eram|iram))'.freeze
  REPORTED = /\b(?:#{OTHERS}|#{MATTER})\b(?: \w+){0,3} (?!estou\b|sou\b|vou\b|seu\b|meu\b)#{PAST}\b/
  # Said without a verb ("Agendado!") or as a place in a list.
  BARE = /\A(?:prontinho |pronto |ja )?(?:agendad|reservad|confirmad|aprovad|garantid|resolvid|cancelad|estornad|liberad)\w*(?: \w+){0,2}[!.]*\z/
  LISTED = /\b(?:seu|sua) (?:nome|vaga|horario)\b.{0,15}\bn[oa] (?:lista|agenda|fila)\b/
  SYMPATHY = /\b(?:sinto muito|lamento|pena|que bom|que ruim|imagino|desculpe|chato)\b.{0,8}\b(?:que|por)\b/
  # States of the goods and places the company sells, not events ("a loja está localizada").
  LASTING = /\b(?:localizad|situad|incluid|disponivel|indicad|recomendad|chamad|interessad|preocupad|enganad|anotad|desatualizad|
                cadastrad[oa]s?\ n[oa]\ (?:lista|catalogo))/x

  # handoff: whether this same answer hands the conversation over, the one thing the
  # agent does carry out.
  # forgot: the customer asked to forget something and the system did.
  def initialize(sources:, handoff: false, forgot: false)
    @forgot = forgot
    @sources = sources.values
    @handoff = handoff
  end

  def codes(reply)
    events = sentences(reply).any? do |sentence|
      !sentence.end_with?('?') && clauses(sentence).any? { |clause| event?(clause) }
    end
    events ? ['action_claim'] : []
  end

  private

  def event?(clause)
    return false if clause.end_with?('?') || clause.match?(Regexp.union(STATES_NOTHING, CORRECTED_NOTE))
    return false if handed_over?(clause) || company_wrote?(clause)

    clause = undone(clause).gsub(/\bja que\b/, 'porque')
    agent_did?(clause) || clause.match?(Regexp.union(REASSURED, BARE, LISTED, WE_MOVED, RECORDED)) || happened?(clause.gsub(HEARD, ''))
  end

  # Without what the system itself did: taking back a sentence, forgetting on request.
  def undone(clause)
    forgot = @forgot && !clause.match?(/\b(?:cadastro|nossos registros|sistema|ficha|historico)\b/)
    clause.gsub(forgot ? Regexp.union(TAKEN_BACK, FORGOT) : TAKEN_BACK, ' ')
  end

  def agent_did?(clause)
    return true if clause.match?(I_DID) || (clause.match?(WE_DID) && !clause.match?(WE_DO))

    clause.scan(/\b\w{2,}ei\b/).any? { |verb| past?(verb) && DID.exclude?(verb) && !verb.match?(/\A(?:verifiqu|consult|chequ|olh)ei\z/) }
  end

  def past?(verb)
    !verb.match?(/[aei]rei\z/) || verb.match?(PAST_IN_REI)
  end

  def happened?(clause)
    return false if clause.match?(LASTING) || clause.match?(SYMPATHY)

    clause.match?(REPORTED) || (clause.match?(STATE) && clause.match?(OWNED))
  end

  def handed_over?(clause)
    @handoff && clause.match?(AiAgents::TeamPromise::HANDOVER_WORDS)
  end

  # What a company text tells as a fact of its own ("já atendemos mais de mil obras").
  def company_wrote?(clause)
    words = AiAgents::TextMatch.content_tokens(clause)
    return false if words.size < 3

    statements.any? { |text| (words - AiAgents::TextMatch.tokens(text)).empty? }
  end
end
