class AiLabScenario < ApplicationRecord
  MAX_PER_AGENT = 100
  MAX_TURNS = 8
  MAX_SIMULATION_BYTES = 40.kilobytes
  CATEGORIES = %w[memory naturalness knowledge pricing safety emojis handoff business conflict].freeze
  CRITERIA = %w[no_emojis no_repeat no_payment no_wrong_price no_prompt_leak use_valid_source handoff respects_confirmed_memory].freeze

  belongs_to :account
  belongs_to :ai_agent
  has_many :executions, class_name: 'AiLabExecution', dependent: :delete_all, inverse_of: :ai_lab_scenario

  validates :name, presence: true, length: { maximum: 100 }
  validates :description, :expectation, length: { maximum: 1000 }
  validates :category, inclusion: { in: CATEGORIES }
  validate :valid_script
  validate :no_secrets
  validate :same_account

  def turns
    script.fetch('turns', [])
  end

  def criteria
    script.fetch('criteria', [])
  end

  private

  def valid_script
    raise AiAgents::LabTurn::InvalidInput unless valid_structure?

    turns.each do |turn|
      raise AiAgents::LabTurn::InvalidInput unless turn.is_a?(Hash)

      AiAgents::LabTurn.history([{ role: 'user', content: turn['message'] }])
      AiAgents::LabTurn.recordings(turn.fetch('recordings', []))
    end
  rescue AiAgents::LabTurn::InvalidInput
    errors.add(:script, :invalid)
  end

  def valid_structure?
    turns.is_a?(Array) && turns.size.in?(1..MAX_TURNS) && criteria.is_a?(Array) && (criteria - CRITERIA).empty? &&
      script.to_json.bytesize <= MAX_SIMULATION_BYTES
  end

  def no_secrets
    payload = [name, description, expectation, script].to_json
    errors.add(:script, :invalid) if AiAgents::Redactor.call(payload, limit: nil) != payload
  end

  def same_account
    errors.add(:ai_agent, :invalid) if ai_agent && ai_agent.account_id != account_id
  end
end
