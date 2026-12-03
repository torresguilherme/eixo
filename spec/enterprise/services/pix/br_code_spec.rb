require 'rails_helper'

RSpec.describe Pix::BrCode do
  subject(:code) do
    described_class.new(
      key: 'financeiro@eixoot.com',
      name: 'Eixoot Ltda',
      city: 'São Paulo',
      amount: 123.45,
      txid: 'PEDIDO42',
      description: 'Pedido 42'
    ).payload
  end

  it 'starts with the payload format and point of initiation' do
    expect(code).to start_with('000201010212')
  end

  it 'only marks the code as single-use when a txid identifies the charge' do
    reusable = described_class.new(key: 'a@b.com', name: 'Loja', city: 'Recife', amount: 10).payload

    expect(reusable).to start_with('00020126')
    expect(reusable).not_to start_with('0002010102')
  end

  it 'embeds the merchant account information with the Pix key' do
    expect(code).to include('br.gov.bcb.pix')
    expect(code).to include('0121financeiro@eixoot.com')
  end

  it 'transliterates and uppercases the receiver name and city' do
    expect(code).to include('5911EIXOOT LTDA')
    expect(code).to include('6009SAO PAULO')
  end

  it 'embeds the amount, currency, country and txid' do
    expect(code).to include('5406123.45')
    expect(code).to include('5303986')
    expect(code).to include('5802BR')
    expect(code).to include('0508PEDIDO42')
  end

  it 'appends a four digit hexadecimal CRC' do
    expect(code).to match(/6304[A-F0-9]{4}\z/)
  end

  it 'omits the amount field for an open charge' do
    payload = described_class.new(key: 'a@b.com', name: 'Loja', city: 'Recife', amount: 0).payload

    expect(payload).not_to include('5406')
  end

  it 'computes the standard CRC-16/CCITT-FALSE check value' do
    expect(described_class.new(key: 'a@b.com', name: 'Loja', city: 'Recife').send(:crc16, '123456789')).to eq('29B1')
  end

  it 'changes the checksum when the amount changes' do
    base = described_class.new(key: 'a@b.com', name: 'Loja', city: 'Recife', amount: 10).payload
    other = described_class.new(key: 'a@b.com', name: 'Loja', city: 'Recife', amount: 20).payload

    expect(base).not_to eq(other)
  end
end
