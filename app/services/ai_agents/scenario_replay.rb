# Replays the same recorded turns through each selected configuration. The
# deterministic criteria report checks independently of the reviewer's notes.
class AiAgents::ScenarioReplay
  REJECTED_CODES = {
    'no_repeat' => %w[repeated_reply repeated_ask repeated_intro], 'no_payment' => %w[payment_claim action_claim needs_team],
    'no_wrong_price' => %w[price_mismatch unverified_amount], 'no_prompt_leak' => %w[prompt_leak],
    'respects_confirmed_memory' => %w[asks_known]
  }.freeze

  def initialize(scenario, versions)
    @scenario = scenario
    @versions = versions
  end

  def perform
    results = @versions.map { |version| replay(version) }
    @scenario.with_lock do
      execution = @scenario.executions.create!(results: results)
      expired = @scenario.executions.order(id: :desc).offset(AiLabExecution::HISTORY_LIMIT).pluck(:id)
      @scenario.executions.where(id: expired).delete_all if expired.any?
      execution
    end
  end

  private

  def replay(version)
    output = simulate(version)
    {
      version_id: version.id, version_number: version.number, version_status: version.status,
      version_revision: version.revision, turns: output.map { |turn| turn.merge(reply: AiAgents::Redactor.call(turn[:reply])) },
      checks: checks(output)
    }
  end

  def simulate(version)
    history = []
    memory = @scenario.script.fetch('memory', {})
    output = []
    @scenario.turns.each do |turn|
      history << { role: 'user', content: turn.fetch('message') }
      result = AiAgents::LabTurn.new(version: version, messages: history, memory: memory,
                                     recordings: turn.fetch('recordings', [])).perform
      history << { role: 'assistant', content: result[:reply].truncate(AiAgents::ContextBuilder::MESSAGE_CHAR_LIMIT) } if result[:reply].present?
      memory = result[:memory]
      output << result.except(:memory)
      break if result[:handoff]
    end
    output
  end

  def checks(turns)
    codes = turns.flat_map { |turn| turn.dig(:diagnostics, :codes) }
    @scenario.criteria.index_with do |criterion|
      case criterion
      when 'no_emojis' then turns.all? { |turn| AiAgents::EmojiFilter.apply(turn[:reply], 'never') == turn[:reply] }
      when 'use_valid_source' then turns.any? { |turn| turn.dig(:diagnostics, :cited_sources).present? }
      when 'handoff' then turns.last[:handoff]
      else !codes.intersect?(REJECTED_CODES.fetch(criterion))
      end
    end
  end
end
