require 'rails_helper'

RSpec.describe Llm::SafeLogger do
  it 'never logs at debug level, so RubyLLM never logs request bodies' do
    io = StringIO.new
    inner = Logger.new(io)
    inner.level = Logger::DEBUG
    logger = described_class.new(inner)

    logger.debug('{"messages":"conversa do cliente"}')
    logger.add(Logger::DEBUG, 'corpo')
    logger.info('POST https://api.example.com/v1/chat/completions')

    expect(logger.debug?).to be(false)
    expect(logger.level).to eq(Logger::INFO)
    expect(io.string).not_to include('conversa do cliente', 'corpo')
    expect(io.string).to include('POST https://api.example.com')
  end

  it 'is the logger RubyLLM uses' do
    Llm::Config.reset!
    Llm::Config.initialize!
    expect(RubyLLM.config.logger).to be_a(described_class)
  end
end
