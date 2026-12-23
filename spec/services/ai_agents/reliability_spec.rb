require 'rails_helper'

# Commercial reliability (beta.22): the battery whose labels and criteria were committed
# before its first run, now a regression, and the rules behind it.
RSpec.describe 'AI agent commercial reliability' do # rubocop:disable RSpec/DescribeClass
  battery = YAML.load_file(Rails.root.join('spec/fixtures/ai_agents/reliability_beta22.yml'))
  let(:account) { create(:account, name: 'Oficina Teste') }

  def source(id, kind, text, **extra)
    AiAgents::PromptBuilder::Source.new(id: id, kind: kind, text: text, **extra)
  end

  def sources_of(company)
    catalog = company['catalog'].each_with_index.map do |(name, price), index|
      source("C#{index}", 'catalog', "#{name}: R$ #{price},00", name: name, price: price.to_d, available: true)
    end
    texts = company['texts'].each_with_index.map { |text, index| source("K#{index}", 'document', text) }
    [*catalog, source('P:service_area', 'profile', company['area'], title: 'Região atendida'), *texts].index_by(&:id)
  end

  # What the model declares for the information it used, as the response contract asks.
  def claims_for(sources, reply)
    sources.values.reject { |entry| entry.kind == 'profile' }.filter_map do |entry|
      written = money(entry.text)
      shared = written & money(reply)
      next { type: 'price', source: entry.id, product: entry.name.to_s, amount: shared.first, value: entry.text } if shared.any?

      numbers = entry.text.scan(/\d+/) & reply.scan(/\d+/)
      { type: 'other', source: entry.id, product: '', amount: nil, value: entry.text } if numbers.any? && entry.kind == 'document' && written.empty?
    end
  end

  def money(text)
    AiAgents::Guard::Money.scan(text).map { |found| found[:amount].to_f }
  end

  def guard_for(company, customer, recent: [])
    AiAgents::Guard.new(sources: sources_of(company), rule_lines: [], agent: build(:ai_agent, account: account, name: company['agent']),
                        facts: AiAgents::Memory::FactSet.new, state: AiAgents::Memory::ConversationState.new,
                        recent_replies: recent, customer_text: customer, said: customer)
  end

  battery['commercial'].each do |company|
    company['cases'].each do |id, customer, reply, expected|
      it "#{id}: #{expected == 'ok' ? 'lets' : "stops (#{expected})"} \"#{reply}\"" do
        guard = guard_for(company, customer, recent: id == 'c27' ? ['A diária custa R$ 85,00.'] : [])
        codes = guard.check({ reply: reply, handoff: false, claims: claims_for(sources_of(company), reply), asks: [], introduces_self: false }).codes
        expected == 'ok' ? expect(codes).to(be_empty) : expect(codes).to(include(expected))
      end
    end
  end

  describe 'a value said without its condition' do
    let(:company) { battery['commercial'].first }

    it 'is completed with the place it is for, before the question' do
      guard = guard_for(company, 'moro em vinhedo, quanto fica pra instalar?')
      expect(guard.completed('A instalação fica em R$ 120,00. Quer seguir?'))
        .to eq('A instalação fica em R$ 120,00. O valor de R$ 120,00 vale para Campinas; para Vinhedo, a equipe confirma. Quer seguir?')
    end

    it 'is completed with the sentence of the company for any other condition' do
      expect(guard_for(company, 'tem desconto?').completed('Temos 7% de desconto.'))
        .to eq('Temos 7% de desconto. A condição completa é: "Desconto de 7% no Pix".')
    end

    it 'is not completed in another language, nor when nothing is missing' do
      expect(guard_for(company, 'desconto?').completed('We offer you 7% off.')).to be_nil
      expect(guard_for(company, 'desconto?').completed('Temos 7% de desconto no Pix.')).to be_nil
    end
  end

  describe 'a limit the reply itself gives' do
    let(:company) { battery['commercial'].second }

    def codes(customer, reply)
      guard_for(company, customer).check({ reply: reply, handoff: false, claims: claims_for(sources_of(company), reply), asks: [],
                                           introduces_self: false }).codes
    end

    it 'cannot be passed over in silence' do
      reply = 'Ele pode ficar aqui, aceitamos cães de até 25 kg.'
      expect(codes('meu cachorro tem 32 kg', reply)).to include('unverified_attribute')
      expect(codes('meu cachorro tem 12 kg', reply)).not_to include('unverified_attribute')
      expect(codes('ele come 500 g por dia', reply)).not_to include('unverified_attribute')
      expect(codes('ele tem 32 kg', 'Enviamos até 25 kg de ração.')).not_to include('unverified_attribute')
      expect(codes('meu cachorro tem 32 kg', 'Infelizmente não, aceitamos cães de até 25 kg.')).not_to include('unverified_attribute')
    end
  end

  battery['intent'].each do |kind, messages|
    messages.each { |message| it("#{kind}: #{message}") { expect(AiAgents::PersonRequest.asked?(message)).to be(kind == 'asks') } }
  end

  battery['questions'].each do |kind, pairs|
    pairs.each do |first, second|
      it "takes \"#{first}\" and \"#{second}\" as #{kind}" do
        subject = AiAgents::Guard::QuestionSubject
        expect(subject.same?(subject.of(first), subject.of(second))).to be(kind == 'same')
      end
    end
  end

  it 'separates a question written right after an emoji' do
    expect(AiAgents::Guard::Questions.strip('Aguenta sim, fica tranquilo 😉 Quanto quer gastar?')).to eq('Aguenta sim, fica tranquilo 😉')
  end

  battery['wording'].each do |written, expected|
    it("writes \"#{expected}\"") { expect(AiAgents::Wording.apply(written, agent: build(:ai_agent, account: account))).to eq(expected) }
  end

  describe AiAgents::Wording do
    let(:agent) { build(:ai_agent, account: account) }

    it 'keeps the treatment the customer or the company chose' do
      reply = 'Vou confirmar com a senhora.'
      expect(described_class.apply(reply, agent: agent, said: 'sou uma senhora de 70 anos')).to eq(reply)
      agent.instructions = 'Trate todos por senhor ou senhora.'
      expect(described_class.apply(reply, agent: agent)).to eq(reply)
    end

    it 'drops the name only right after a reply that used it' do
      reply = 'Certo, Davi! O pedido está no nome de Davi.'
      expect(described_class.apply(reply, agent: agent, name: 'Davi', last_reply: 'Oi, Davi!')).to eq('Certo! O pedido está no nome de Davi.')
      expect(described_class.apply(reply, agent: agent, name: 'Davi', last_reply: 'Oi!')).to eq(reply)
    end

    it 'says once that the conversation was handed over, without a deadline' do
      said = described_class.handover('Entendi o problema.', locale: 'pt_BR')
      expect(said).to eq('Entendi o problema. Já passei a sua mensagem para a equipe, que continua o atendimento por aqui.')
      expect(described_class.handover(said, locale: 'pt_BR')).to eq(said)
      expect(described_class.handover('Vou passar para a equipe.', locale: 'pt_BR')).to eq('Vou passar para a equipe.')
    end
  end

  describe 'knowledge retrieval' do
    battery['retrieval'].each do |company|
      it 'finds the right piece among the first eight for every question' do
        saved = AiKnowledgeSource.create!(account: account, name: 'Notas', kind: 'text', status: 'ready')
        revision = saved.revisions.create!(account: account, number: 1, status: 'ready')
        ids = company['texts'].map do |text|
          revision.chunks.create!(account_id: account.id, kind: 'passage', data: { 'text' => text },
                                  search_text: AiKnowledgeChunk.normalize_for_search(text)).id
        end
        missed = company['queries'].reject do |query, wanted, earlier|
          hits = AiAgents::Knowledge::Retriever.new(account, query: query, earlier: earlier.to_s).call
          hits.first(8).map { |hit| hit.piece.id }.include?(ids[wanted])
        end
        expect(missed).to be_empty
      end
    end
  end
end
