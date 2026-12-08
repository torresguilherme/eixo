# == Schema Information
#
# Table name: automation_flow_steps
#
#  id                 :bigint           not null, primary key
#  kind               :string           not null
#  payload            :jsonb            not null
#  position           :integer          not null
#  position_x         :integer
#  position_y         :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  automation_flow_id :bigint           not null
#
# Indexes
#
#  index_automation_flow_steps_on_automation_flow_id               (automation_flow_id)
#  index_automation_flow_steps_on_automation_flow_id_and_position  (automation_flow_id,position) UNIQUE
#
# One ordered step of an AutomationFlow. An `action` step carries the same
# `{ action_name, action_params }` shape the flat rule builder uses; a `wait` step
# carries `{ minutes }`; an `if` step carries `{ conditions, then: [...], else: [...] }`
# and branches on deal conditions. A `message` step sends a rich bot message without
# waiting; an `ask` step sends a question and parks the run until the contact answers,
# capturing the answer into a chosen field. A `goto` step jumps to the top-level step
# whose `payload.label` matches; an `end` step finishes the run early. `position_x`/
# `position_y` record where the step sits on the canvas; a step without them falls back to
# an automatic layout. Keeping action payloads identical to rule actions means the runtime
# can hand a step straight to the existing action services.
class AutomationFlowStep < ApplicationRecord
  KINDS = %w[action wait if message ask goto end survey].freeze
  # Only actions and waits may live inside a branch; nesting an `if` inside an `if` is
  # out of scope, and the runtime would need a deeper stack than the one it keeps.
  # `goto`/`end` and their labels are top-level only, so a branch cannot jump out of the
  # list it belongs to.
  BRANCH_KINDS = %w[action wait].freeze
  BRANCHES = %w[then else].freeze
  # Attachment sending targets a stored file owned by an AutomationRule; flows have no
  # file store yet, so it is out of the flow vocabulary for now.
  UNSUPPORTED_ACTIONS = %w[send_attachment].freeze
  # The interactive content types a bot message or question may use. `text` is the
  # universal fallback; `input_select` renders as buttons/options where the channel supports
  # them and degrades to numbered text where it does not. Rich `form` inputs come later.
  MESSAGE_CONTENT_TYPES = %w[text input_select].freeze
  # The input types an `ask` step can request. `text` accepts any free-text answer;
  # `input_select` expects the contact to pick one of the step's items.
  ASK_CONTENT_TYPES = %w[text input_select].freeze
  # Where a captured answer is stored. `contact` and `deal` write to that record's custom
  # attributes; `variable` keeps it on the run, so a later step can read it.
  ASK_TARGETS = %w[contact deal variable].freeze
  # A step's label names it so a `goto` can jump to it. Labels are short and optional; only
  # top-level steps carry one.
  LABEL_MAX_LENGTH = 60

  belongs_to :automation_flow

  include AutomationFlowStep::ConversationalContent

  validates :kind, inclusion: { in: KINDS }
  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :validate_payload
  validate :validate_label

  def action?
    kind == 'action'
  end

  def wait?
    kind == 'wait'
  end

  def if?
    kind == 'if'
  end

  def message?
    kind == 'message'
  end

  def ask?
    kind == 'ask'
  end

  def goto?
    kind == 'goto'
  end

  def end?
    kind == 'end'
  end

  def survey?
    kind == 'survey'
  end

  # The label that names this step as a jump target, or nil when it has none. A goto step's
  # `label` is its destination, not its own name, so it is never a target itself.
  def label
    return nil if goto? || end?

    payload['label'].presence
  end

  # True when the step must send a bot message as it runs. `ask` also sends, but parks the
  # run afterwards instead of advancing.
  def sends_message?
    message? || ask?
  end

  # The wait length, in minutes, for a wait step.
  def wait_minutes
    payload['minutes'].to_i
  end

  # The ordered branch steps for an if step's branch ('then' or 'else'), or [] when the
  # branch is empty. Each entry is the raw `{ 'kind' =>, 'payload' => }` hash.
  def branch_steps(branch)
    Array(payload[branch])
  end

  # Turns the builder's step list into the attributes `ordered_steps=` expects. Payloads
  # are kept as plain hashes; for an `if` step the nested then/else branch steps are
  # reduced to their own kind/payload so no extra keys reach the stored branch. A top-level
  # step's canvas coordinates are carried through; branch steps keep none.
  def self.normalize_steps(steps)
    Array(steps).map do |step|
      step = step.to_unsafe_h if step.respond_to?(:to_unsafe_h)
      step = step.with_indifferent_access
      {
        kind: step[:kind],
        payload: normalize_payload(step[:kind], step[:payload]),
        position_x: step[:position_x],
        position_y: step[:position_y]
      }
    end
  end

  def self.normalize_payload(kind, payload)
    payload = payload.to_h.with_indifferent_access
    return payload unless kind.to_s == 'if'

    payload.merge(
      'then' => normalize_branch(payload[:then]),
      'else' => normalize_branch(payload[:else])
    )
  end

  def self.normalize_branch(branch)
    Array(branch).filter_map do |step|
      step = step.to_unsafe_h if step.respond_to?(:to_unsafe_h)
      next unless step.is_a?(Hash)

      step = step.with_indifferent_access
      { 'kind' => step[:kind], 'payload' => step[:payload].to_h }
    end
  end

  # Each kind owns its payload rules. Unknown kinds are already rejected by the kind
  # inclusion check, so a lookup that misses falls back to the action rules.
  PAYLOAD_VALIDATORS = {
    'if' => :validate_if_payload,
    'wait' => :validate_wait_payload,
    'message' => :validate_message_payload,
    'ask' => :validate_ask_payload,
    'goto' => :validate_goto_payload,
    'end' => :validate_end_payload,
    'survey' => :validate_survey_payload,
    'action' => :validate_action_payload
  }.freeze

  private

  def validate_payload
    return unless KINDS.include?(kind)

    send(PAYLOAD_VALIDATORS.fetch(kind, :validate_action_payload))
  end

  # A goto names the top-level step it jumps to. An empty label would point nowhere, so it
  # is required.
  def validate_goto_payload
    errors.add(:payload, 'goto requires a label') if payload['label'].to_s.strip.blank?
  end

  # An end step carries no payload; its presence alone finishes the run.
  def validate_end_payload
    errors.add(:payload, 'end takes no payload') if payload.present?
  end

  # A survey step carries only its optional name (`label`); the survey body comes from the
  # inbox config at run time. Any other key is a mistake.
  def validate_survey_payload
    return if (payload.keys - ['label']).empty?

    errors.add(:payload, 'survey takes no payload')
  end

  # A label is optional on any top-level step, but when set it must be short and unique
  # within the flow, since a goto resolves it by name.
  def validate_label
    return if label.nil?
    return errors.add(:payload, "label must be at most #{LABEL_MAX_LENGTH} characters") if label.length > LABEL_MAX_LENGTH

    duplicates = sibling_labels.select { |sibling_label| sibling_label == label }
    errors.add(:payload, "label #{label} is already used") if duplicates.any?
  end

  # The labels of the other top-level steps of the same flow. Steps are rebuilt in memory
  # by `ordered_steps=`, so the association target (not a fresh query) is what holds the
  # siblings at validation time. Branch steps never carry a label, so the top-level list
  # is the whole label space.
  def sibling_labels
    return [] unless automation_flow

    automation_flow.steps.reject { |sibling| sibling.equal?(self) }.filter_map(&:label)
  end

  # HTTP params deliver numbers as strings, so the wait accepts an integer or a numeric
  # string and rejects anything that is not a whole number of minutes in range.
  def validate_wait_payload
    minutes = Integer(payload['minutes'], exception: false)
    in_range = minutes&.between?(AutomationRule::EXECUTION_DELAY_RANGE.min, AutomationRule::EXECUTION_DELAY_RANGE.max)
    errors.add(:payload, 'wait must be between 10 minutes and 30 days') unless in_range
  end

  def validate_action_payload
    action_name = payload['action_name']
    if action_name.blank?
      errors.add(:payload, 'action_name is required')
    elsif UNSUPPORTED_ACTIONS.include?(action_name)
      errors.add(:payload, "action #{action_name} is not supported in flows")
    elsif actions_attributes.exclude?(action_name)
      errors.add(:payload, "action #{action_name} is not supported")
    end
  end

  def actions_attributes
    AutomationRule.new.actions_attributes
  end

  # An if step branches on the same deal conditions the trigger uses. Both branches may
  # be empty (a no-op), but each branch step must be a supported action or wait. Nested
  # ifs and unsupported actions are rejected here so the runtime never meets them.
  def validate_if_payload
    validate_if_conditions
    BRANCHES.each { |branch| validate_branch_steps(branch) }
  end

  def validate_if_conditions
    conditions = Array(payload['conditions']).select { |condition| condition.respond_to?(:to_h) }
    return errors.add(:payload, 'if requires conditions') if conditions.empty?
    return if CrmPipeline::Deals::AutomationConditionService.include_condition_keys?(conditions)

    errors.add(:payload, 'if has an unsupported condition attribute')
  end

  def validate_branch_steps(branch)
    steps = payload[branch]
    return if steps.nil?

    return errors.add(:payload, "if #{branch} must be a list") unless steps.is_a?(Array)

    error = steps.lazy.filter_map { |step| branch_step_error(branch, step) }.first
    errors.add(:payload, error) if error
  end

  # The first reason a branch step is rejected, or nil when it is a valid action or wait.
  def branch_step_error(branch, step)
    step = normalize_step_hash(step)
    return "if #{branch} only allows action or wait steps" unless step.is_a?(Hash) && BRANCH_KINDS.include?(step[:kind])
    return nil unless step[:kind].to_s == 'action'
    return nil if supported_branch_action?(step[:payload])

    "if #{branch} action #{step[:payload].to_h['action_name']} is not supported"
  end

  def normalize_step_hash(step)
    step.respond_to?(:to_h) ? step.to_h.with_indifferent_access : step
  end

  def supported_branch_action?(action_payload)
    action_name = action_payload.to_h['action_name']
    return false if action_name.blank?
    return false if UNSUPPORTED_ACTIONS.include?(action_name)

    actions_attributes.include?(action_name)
  end
end
