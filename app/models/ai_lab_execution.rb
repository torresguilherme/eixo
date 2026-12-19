class AiLabExecution < ApplicationRecord
  HISTORY_LIMIT = 20

  belongs_to :ai_lab_scenario, inverse_of: :executions
end
