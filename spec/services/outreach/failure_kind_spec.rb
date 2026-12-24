require 'rails_helper'

RSpec.describe Outreach::FailureKind do
  it 'reads the code wherever each provider writes it' do
    { '131026: Message undeliverable' => :recipient, '(#131030) Recipient phone number not in allowed list' => :recipient,
      '[HTTP 400] 21211 : Invalid To' => :recipient, '63016 - Outside the window' => :recipient, 'Error code: 63051' => :restricted,
      '{"exists"=>false, "number"=>"55"}' => :recipient, 'Connection Closed' => :disconnected, 'qualquer coisa' => :unknown,
      I18n.t('outreach.no_provider_answer', locale: :pt_BR) => :network }.each do |text, kind|
      expect(described_class.from_response(text: text)).to eq(kind), text
    end
  end

  it 'prefers the code of the answer and falls back to the HTTP status' do
    expect(described_class.from_response(text: 'x', code: 190, http: 400)).to eq(:credential)
    expect(described_class.from_response(text: 'x', code: 132_001, http: 400)).to eq(:invalid_message)
    expect([401, 404, 429, 503, 400].map { |status| described_class.from_response(text: 'x', http: status) })
      .to eq(%i[credential disconnected throttled network unknown])
  end

  it 'treats a missing answer as the network' do
    errors = [Net::ReadTimeout.new, SocketError.new, Errno::ECONNREFUSED.new]
    expect(errors.map { |error| described_class.from_exception(error) }.uniq).to eq([:network])
  end
end
