require 'rails_helper'

RSpec.describe AiAgents::EmojiFilter do
  def apply(text, mode = 'never')
    described_class.apply(text, mode)
  end

  it 'removes every emoji, including composed ones, flags and skin tones' do
    expect(apply('Oi 👋🏽 família 👨‍👩‍👧 Brasil 🇧🇷 ok ✅')).to eq('Oi família Brasil ok')
  end

  it 'keeps digits of keycaps, accents, numbers, punctuation and line breaks' do
    expect(apply("Opção 1️⃣: São R$ 1.800,00!\nAté já 😉")).to eq("Opção 1: São R$ 1.800,00!\nAté já")
  end

  it 'never touches links' do
    expect(apply('Veja https://loja.com/🎉promo 🎉')).to eq('Veja https://loja.com/🎉promo')
  end

  it 'keeps ©, ® and ™' do
    expect(apply('Marca™ e ©2026 ®')).to eq('Marca™ e ©2026 ®')
  end

  it 'leaves no space before punctuation' do
    expect(apply('Pronto 🙂!')).to eq('Pronto!')
  end

  it 'keeps at most two emojis in moderate mode' do
    expect(apply('Oi 😀 tudo 👍 certo 🎉 sim 🚀', 'moderate')).to eq('Oi 😀 tudo 👍 certo sim')
  end

  it 'leaves the text untouched in natural mode' do
    expect(apply('Oi 😀😀😀', 'natural')).to eq('Oi 😀😀😀')
  end
end
