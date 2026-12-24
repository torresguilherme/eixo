# What the company's information says about money, worked out by EIXO and not by the model.
#
# The model reads the conversation and points at things: which value of the company (by its
# code, never by its amount), how many, for how long. EIXO reads the amount from the source,
# checks that it is for this customer's case, does the math and writes the result in the reply.
# The request travels in the same JSON answer (AiAgents::Commerce::Contract), so it takes no
# extra call and works with every provider, with or without native tool calling.
#
#   Values      every amount and percentage of the sources, with a code
#   Case        what the customer said: how many, how long, when, where
#   Conditions  whether a value is for that case
#   Quote       one calculation
#   Settlement  the calculations of one answer, and the amounts they allow in the reply
#   Toolbox     read-only lookups when what is needed did not come with the question
module AiAgents::Commerce
  # A price, a quantity, a date or a way to pay: anything else is answered without this.
  ASKS = Regexp.union(
    /\b(?:quant[oa]s?|preco|valor(?:es)?|custa\w*|cust[oa]|total|tudo(?! (?:bem|bom|certo|joia|ok|tranquilo))|orcamento|cobra\w*|pag\w+)\b/,
    /\b(?:desconto|promoc\w+|taxa|frete|entreg\w+|sinal|parcel\w+|pix|cartao|boleto|diaria|pacote|plano|barato|caro|compensa)\b/,
    /\b(?:economi\w+|gratis|reais|how much|price|cost|cuanto|precio)\b/
  )

  module_function

  # text: the customer's latest messages.
  def needed?(text)
    plain = AiAgents::TextMatch.normalize(text)
    plain.match?(ASKS) || plain.match?(/\d/) || plain.split.any? { |word| AiAgents::Commerce::Case::NUMBERS.fetch(word, 0) > 1 }
  end
end
