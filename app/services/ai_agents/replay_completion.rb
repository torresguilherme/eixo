# In-process completion for the laboratory. It cannot construct an HTTP client
# or read provider credentials. Recordings are provided per simulated turn.
class AiAgents::ReplayCompletion
  MODEL = 'recorded-response'.freeze
  CONFIG = Struct.new(:provider, :model).new('replay', MODEL).freeze
  FALLBACK = { reply: 'Posso ajudar com informações da empresa.', handoff: false }.to_json.freeze
  RESPONSE_LIMIT = 8000
  RECORDING_LIMIT = 3

  def initialize(recordings)
    @recordings = recordings.dup
    @last_recording = nil
  end

  def call(**)
    @last_recording = @recordings.shift || @last_recording || FALLBACK
    content = @last_recording
    AiProviders::Completion::Response.new(content: content, input_tokens: 0, output_tokens: 0, model: MODEL, latency_ms: 0)
  end
end
