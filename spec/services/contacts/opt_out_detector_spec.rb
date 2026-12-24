require 'rails_helper'

RSpec.describe Contacts::OptOutDetector do
  let(:conversation) { create(:conversation) }
  let(:contact) { conversation.contact }

  def write(content)
    create(:message, account: conversation.account, inbox: conversation.inbox, conversation: conversation, message_type: :incoming,
                     sender: contact, content: content)
  end

  def revoked?
    ContactCommunicationPreference.for(contact).marketing_revoked?
  end

  ['SAIR', 'Parar.', 'pare!', 'STOP', 'Quero me descadastrar', 'descadastro', 'me tira da lista', 'Me remova dessa lista, por favor',
   'Quero sair da lista de transmissão', 'Pare de me mandar mensagens', 'para de enviar msg', 'parem com essas mensagens',
   'Não quero mais receber mensagens', 'não quero receber promoções', 'Não quero mais promoção', 'Bom dia, não me mande mais propaganda',
   'não me envie mais mensagens, obrigada', 'Cancelar minha inscrição', 'não autorizo mensagens promocionais'].each do |text|
    it "honours #{text.inspect}" do
      write(text)
      expect(revoked?).to be true
    end
  end

  ['Quero cancelar o pedido', 'vou sair às 18h', 'pode parar o carro na garagem?', 'não quero mais o plano', 'para', 'não quero receber hoje',
   'Não quero mais nada, obrigado', 'quero receber promoções', 'não recebi mensagens', 'tem lista de preços?', 'remover um item',
   'não quero mensagem de voz, prefiro texto', 'parar de fumar tem desconto?', 'cancelar', 'me tira uma dúvida'].each do |text|
    it "leaves #{text.inspect} to the team" do
      write(text)
      expect(revoked?).to be false
    end
  end

  it 'reads a bare word as an answer when a person has just asked something' do
    create(:message, account: conversation.account, inbox: conversation.inbox, conversation: conversation, message_type: :outgoing,
                     sender: create(:user, account: conversation.account), content: 'Prefere continuar ou parar?')
    write('Parar')
    expect(revoked?).to be false

    write('Não quero mais receber mensagens')
    expect(revoked?).to be true
  end

  it 'honours the word an automatic message offered' do
    create(:message, account: conversation.account, inbox: conversation.inbox, conversation: conversation, message_type: :outgoing, sender: nil,
                     content_attributes: { automation_rule_id: 1 }, content: 'Quer receber ofertas?')
    write('Sair')
    expect(revoked?).to be true
  end

  it 'writes the history once and never brings the consent back by itself' do
    write('sair')
    write('sair')
    write('Oi, quero comprar')

    expect(ContactConsentEvent.where(contact: contact).pluck(:decision, :source)).to eq([%w[revoked customer_message]])
    expect(revoked?).to be true
  end
end
