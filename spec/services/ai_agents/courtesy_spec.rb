require 'rails_helper'

RSpec.describe AiAgents::Courtesy do
  def closing(texts)
    texts.select { |text| described_class.courteous?(text) }
  end

  # Phrases used while writing the list, then phrases written afterwards to judge it.
  it 'recognises what closes a subject' do
    development = ['Obrigado', 'obrigadaaa!!', 'valeu', 'Beleza', 'até mais', 'ok 👍', '👍', 'Muito obrigada pela atenção', 'blz vlw',
                   'Que Deus abençoe, obrigada']
    evaluation = ['Brigadão', 'obrigdo', 'Show, valeu mesmo!', 'Perfeito, boa noite', 'Tchau, bom fim de semana', 'certo, obrigado gente', '🙏',
                  'Agradecida pelo atendimento']
    expect(closing(development + evaluation)).to eq(development + evaluation)
  end

  it 'leaves to the agent whatever may be a request' do
    development = ['Obrigado, e o preço do disjuntor?', 'Bom dia', 'Oi', 'ok, quero dois', 'Valeu, amanhã passo aí para pegar', 'obrigado?', '2']
    evaluation = ['Beleza mas ainda não funcionou', 'Obrigada, só que veio quebrado', 'Certo. Me manda o pix', 'boa tarde', 'não',
                  'Perfeito, pode mandar', 'ok então cancela']
    expect(closing(development + evaluation)).to be_empty
  end
end
