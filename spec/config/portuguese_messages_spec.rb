require 'rails_helper'

RSpec.describe I18n do
  def keys(tree, prefix = nil)
    tree.flat_map { |key, value| value.is_a?(Hash) ? keys(value, [prefix, key].compact.join('.')) : [[prefix, key].compact.join('.')] }
  end

  it 'has every text the sign-in library sends' do
    texts = keys(described_class.t('devise_token_auth', locale: :en))
    missing = texts.reject { |key| described_class.exists?("devise_token_auth.#{key}", locale: :pt_BR, fallback: false) }

    expect(texts).not_to be_empty
    expect(missing).to be_empty
  end

  it 'joins lists the Portuguese way' do
    expect(described_class.with_locale(:pt_BR) { %w[nome telefone cidade].to_sentence }).to eq('nome, telefone e cidade')
  end

  it 'names the fields of a refused form' do
    messages = described_class.with_locale(:pt_BR) { Deal.new(value: 'R$ 10').tap(&:valid?).errors.full_messages }

    expect(messages).to include(a_string_starting_with('Valor '), a_string_starting_with('Nome não pode'))
    expect(messages.join).not_to match(/Value|Name/)
  end
end
