# Whether the customer only thanked, agreed or said goodbye, which after a closing asks
# for nothing. Strict on purpose: every word has to be courteous and one of them has to
# end the subject, so a word it does not know, a question, a number or a photo sends the
# message to the agent. There the model judges what this list cannot
# (AiAgents::Pipeline, "no_reply"). A greeting alone ("bom dia") opens a subject.
module AiAgents::Courtesy
  ENDINGS = %w[
    obrigado obrigada obrigadao brigado brigada obg obgd vlw valeu grato grata agradeco agradecido agradecida gratidao
    tchau xau flw falou fui abraco abracos bjs beijos ok okay oks blz beleza certo combinado entendi entendido perfeito
    otimo otima excelente show joia top maravilha massa sim ta ate thanks thank bye gracias
  ].freeze
  FILLERS = %w[
    muito muita mesmo pela pelo por para pra a o as os e de do da tudo todos todas voces voce vcs vc bem bom boa dia tarde
    noite semana fim final feriado mais logo breve amanha proxima ate atencao ajuda atendimento gentileza paciencia retorno
    deus abencoe igualmente tambem tbm gente pessoal equipe moca moco amigo amiga querido querida entao ai la ja foi you
    que so isso era nada um uma ser aqui viu ne ta esta estava demais trabalho
  ].freeze
  MAX_WORDS = 14
  # Long enough for one wrong letter ("obrigdo") not to make it another word.
  FUZZY_LENGTH = 6

  module_function

  def only?(messages)
    messages = messages.to_a
    messages.any? && messages.all? { |message| message.attachments.empty? && courteous?(message.content) }
  end

  def courteous?(text)
    return false if text.blank? || text.include?('?')

    words = AiAgents::TextMatch.tokens(text).map { |word| word.squeeze.presence || word }
    return emoji_only?(text) if words.empty?

    words.size <= MAX_WORDS && all_courteous?(words)
  end

  def all_courteous?(words)
    endings, others = words.partition { |word| ending?(word) }
    endings.any? && others.all? { |word| filler?(word) }
  end

  def ending?(word)
    SQUEEZED_ENDINGS.include?(word) || (word.length >= FUZZY_LENGTH && close_to_ending?(word))
  end

  def filler?(word)
    SQUEEZED_FILLERS.include?(word)
  end

  def close_to_ending?(word)
    LONG_ENDINGS.any? { |ending| DidYouMean::Levenshtein.distance(word, ending) == 1 }
  end

  def emoji_only?(text)
    text.match?(/\p{Emoji_Presentation}|\p{Extended_Pictographic}/)
  end

  # "Obrigadooo" and "valeuuu": repeated letters count once on both sides.
  SQUEEZED_ENDINGS = ENDINGS.to_set(&:squeeze).freeze
  SQUEEZED_FILLERS = FILLERS.to_set(&:squeeze).freeze
  LONG_ENDINGS = SQUEEZED_ENDINGS.select { |word| word.length >= FUZZY_LENGTH }.freeze
end
