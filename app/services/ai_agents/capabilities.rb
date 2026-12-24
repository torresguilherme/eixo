# What an agent can and cannot do, for the person who runs the company. Not a setting: it
# describes what the code gives the agent. Everything it can write is in the answer format
# (ResponseParser::SCHEMA and Commerce::Contract), which has no field for an action, and
# ConversationWriter only writes messages and private notes.
class AiAgents::Capabilities
  ALWAYS = %w[answer remember handoff].freeze
  NEVER = %w[change_prices grant_discounts charge confirm_payments refund finance orders appointments].freeze

  def initialize(agent)
    @agent = agent
  end

  def as_json(*)
    { can: ALWAYS + optional.select { |_, on| on }.keys, off: optional.reject { |_, on| on }.keys, cannot: NEVER }
  end

  private

  # What the company turns on or off: reading the catalog, and who sends the answer.
  def optional
    modes = @agent.channels.map(&:mode)
    { 'catalog' => @agent.use_catalog?, 'calculate' => @agent.use_catalog?, 'suggest' => modes.include?('suggest'), 'send' => modes.include?('auto') }
  end
end
