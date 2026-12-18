require 'rails_helper'
require 'support/knowledge_fixtures'

RSpec.describe AiAgents::Knowledge::Extractor do
  def extract(path, name)
    described_class.call(file_path: path, filename: name, byte_size: File.size(path))
  end

  def refusal(path, name)
    extract(path, name)
    nil
  rescue AiAgents::Knowledge::UnsupportedFileError => e
    e.code
  end

  describe 'security: the real content decides, not the extension' do
    it 'refuses a macro-enabled document' do
      path = KnowledgeFixtures.path('macro.docm', 'not really a document')
      expect(refusal(path, 'macro.docm')).to be_present
    end

    it 'refuses an old binary Office file with conversion guidance' do
      path = KnowledgeFixtures.legacy_office
      error = nil
      begin
        extract(path, 'planilha.doc')
      rescue AiAgents::Knowledge::UnsupportedFileError => e
        error = e
      end

      expect(error.code).to eq('legacy_office')
      expect(error.detail).to eq('doc')
    end

    it 'refuses a file larger than the limit' do
      path = KnowledgeFixtures.path('big.txt', 'conteudo')
      error = nil
      begin
        described_class.call(file_path: path, filename: 'big.txt',
                             byte_size: AiAgents::Knowledge::Limits::MAX_FILE_BYTES + 1)
      rescue AiAgents::Knowledge::UnsupportedFileError => e
        error = e
      end

      expect(error.code).to eq('too_large')
    end

    it 'refuses an archive with too many entries (zip bomb)' do
      path = KnowledgeFixtures.zip_bomb(AiAgents::Knowledge::Limits::MAX_ZIP_ENTRIES + 1)
      expect(refusal(path, 'bomb.xlsx')).to eq('too_many_entries')
    end

    it 'refuses an empty file' do
      path = KnowledgeFixtures.path('empty.txt', '')
      expect(refusal(path, 'empty.txt')).to eq('too_large')
    end
  end

  describe 'text and markdown' do
    it 'reads paragraphs as separate passages' do
      path = KnowledgeFixtures.path('notas.txt', "Pergunta?\n\nResposta longa.\n")
      result = extract(path, 'notas.txt')

      expect(result.format).to eq(:text)
      expect(result.extraction.passages.map(&:text)).to eq(['Pergunta?', 'Resposta longa.'])
    end

    it 'reads Windows-1252 as UTF-8' do
      path = KnowledgeFixtures.path('velho.txt', "Ação é rápida\n".encode('Windows-1252'))
      result = extract(path, 'velho.txt')

      expect(result.extraction.passages.first.text).to eq('Ação é rápida')
    end

    it 'refuses a file with no readable text' do
      path = KnowledgeFixtures.path('vazio.txt', "  \n\n  ")
      expect(refusal(path, 'vazio.txt')).to eq('no_text')
    end
  end

  describe 'csv' do
    it 'keeps every row with its headers, semicolon separated' do
      path = KnowledgeFixtures.path('tabela.csv', "Codigo;Produto;Preco\nA1;Bolo;1.234,56\nA2;Torta;45,00\n")
      result = extract(path, 'tabela.csv')

      expect(result.extraction.records.map(&:headers).uniq).to eq([%w[Codigo Produto Preco]])
      expect(result.extraction.records.map(&:cells)).to eq([['A1', 'Bolo', '1.234,56'], ['A2', 'Torta', '45,00']])
    end

    it 'skips empty lines but keeps the line number of the ones it reads' do
      path = KnowledgeFixtures.path('buracos.csv', "Produto;Preco\nBolo;10\n\nTorta;20\n")
      result = extract(path, 'buracos.csv')

      expect(result.extraction.records.map(&:row_number)).to eq([2, 4])
    end

    it 'detects the comma separator too' do
      path = KnowledgeFixtures.path('virgula.csv', "Produto,Preco\nBolo,10\n")
      expect(extract(path, 'virgula.csv').extraction.records.first.cells).to eq(%w[Bolo 10])
    end
  end

  describe 'docx' do
    it 'reads paragraphs and table rows' do
      path = KnowledgeFixtures.docx(paragraphs: ['Nossa politica'],
                                    tables: [[%w[Produto Preco], ['Bolo', 'R$ 45,00']]])
      result = extract(path, 'doc.docx')

      expect(result.format).to eq(:docx)
      expect(result.extraction.passages.map(&:text)).to eq(['Nossa politica'])
      expect(result.extraction.records.first.cells).to eq(['Bolo', 'R$ 45,00'])
      expect(result.extraction.records.first.headers).to eq(%w[Produto Preco])
    end
  end

  describe 'xlsx' do
    it 'reads every sheet, keeping the sheet name, the line and the whole row' do
      path = KnowledgeFixtures.xlsx(
        'Precos' => [%w[Codigo Produto Preco], ['A1', 'Bolo', '65.9']],
        'Estoque' => [%w[Produto Qtd], %w[Torta 3]]
      )
      result = extract(path, 'planilha.xlsx')

      expect(result.extraction.records.map { |r| [r.sheet, r.row_number] }).to eq([['Precos', 2], ['Estoque', 2]])
      expect(result.extraction.records.first.cells).to eq(['A1', 'Bolo', '65.9'])
    end

    it 'keeps the real row number when a line is empty' do
      path = KnowledgeFixtures.xlsx('Precos' => [%w[Produto Preco], %w[Bolo 10], [], %w[Torta 20]])
      result = extract(path, 'planilha.xlsx')

      expect(result.extraction.records.map(&:row_number)).to eq([2, 4])
    end
  end

  describe 'pdf' do
    it 'reads text per page' do
      path = KnowledgeFixtures.pdf(Rails.root.join('spec/assets/sample.pdf').to_s)
      result = extract(path, 'exemplo.pdf')

      expect(result.format).to eq(:pdf)
      expect(result.extraction.page_count).to be >= 1
      expect(result.extraction.passages.first.text).to be_present
    end

    it 'refuses a PDF with no extractable text (a scan)' do
      path = KnowledgeFixtures.scanned_pdf
      expect(refusal(path, 'digitalizado.pdf')).to eq('scanned_pdf')
    end

    it 'refuses a corrupt PDF without raising' do
      path = KnowledgeFixtures.path('quebrado.pdf', "%PDF-1.4\nnot a real pdf\n")
      expect(refusal(path, 'quebrado.pdf')).to eq('corrupt_file')
    end
  end
end
