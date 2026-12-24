# The days of the week in a reply to somebody who writes in English, so that they can be
# compared with what the company wrote in Portuguese ("preço em sábado").
module AiAgents::Weekdays
  ENGLISH = { 'monday' => 'segunda', 'tuesday' => 'terca', 'wednesday' => 'quarta', 'thursday' => 'quinta', 'friday' => 'sexta',
              'saturday' => 'sabado', 'sunday' => 'domingo', 'holiday' => 'feriado' }.freeze
  NAMES = /\b(#{ENGLISH.keys.join('|')})s?\b/i

  def self.in_portuguese(text)
    text.to_s.gsub(NAMES) { ENGLISH[Regexp.last_match(1).downcase] }
  end
end
