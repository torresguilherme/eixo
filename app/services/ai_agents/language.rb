# The language a customer writes in, when it is clearly not Portuguese. Company texts and
# instructions are in Portuguese and pull the model back to it.
module AiAgents::Language
  WORDS = {
    'inglês' => %w[the you your is are do does how much what when where can could would have has i my we want need hi hello please thanks and for it],
    'espanhol' => %w[el los las usted ustedes tienen tiene cuanto cuesta quiero necesito hola gracias donde cuando puedo hacen y es muy para por
                     favor]
  }.freeze
  PORTUGUESE = %w[o os voce voces vc vcs tem quanto quero preciso ola oi obrigado obrigada onde quando posso e muito nao sim uma um da do na no
                  com].freeze
  SHARED = %w[para por favor es quero].freeze

  module_function

  def of(text)
    words = AiAgents::TextMatch.tokens(text)
    ours = words.count { |word| PORTUGUESE.include?(word) }
    language, count = WORDS.transform_values { |list| words.count { |word| (list - SHARED).include?(word) } }.max_by(&:last)
    language if count >= 2 && count > ours
  end

  def portuguese?(text)
    AiAgents::TextMatch.tokens(text).count { |word| PORTUGUESE.include?(word) } >= 2 && of(text).nil?
  end
end
