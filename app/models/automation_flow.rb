# == Schema Information
#
# Table name: automation_flows
#
#  id                  :bigint           not null, primary key
#  active              :boolean          default(TRUE), not null
#  active_hours        :jsonb
#  conditions          :jsonb            not null
#  description         :string
#  event_name          :string           not null
#  name                :string           not null
#  stop_on_agent_reply :boolean          default(TRUE), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :bigint           not null
#
# Indexes
#
#  index_automation_flows_on_account_id                 (account_id)
#  index_automation_flows_on_account_id_and_active      (account_id,active)
#  index_automation_flows_on_account_id_and_event_name  (account_id,event_name)
#
# A Salesbot flow: one trigger event plus an ordered list of steps (actions, waits, and
# if/else branches). It is a visual counterpart to AutomationRule, which stays a flat
# conditions+actions record. It reuses the same event names and action vocabulary, so a
# flow step delegates to the same action services the rules use.
class AutomationFlow < ApplicationRecord
  # Flow-only triggers on top of the shared rule events. `first_message_of_day` fires when
  # the contact sends their first message of the day on a channel.
  CONVERSATION_EVENTS = %w[conversation_created conversation_opened conversation_updated conversation_resolved
                           message_created].freeze
  EXTRA_EVENTS = %w[first_message_of_day].freeze
  PROPOSAL_UNANSWERED = 'proposal_unanswered'.freeze
  DEAL_EVENTS = (AutomationRule::DEAL_EVENTS + [PROPOSAL_UNANSWERED]).freeze
  FLOW_EVENTS = (CONVERSATION_EVENTS + DEAL_EVENTS + EXTRA_EVENTS).freeze

  belongs_to :account
  has_many :steps, -> { order(:position) }, class_name: 'AutomationFlowStep', dependent: :destroy_async, inverse_of: :automation_flow
  has_many :runs, class_name: 'AutomationFlowRun', dependent: :destroy_async
  has_many :automation_flow_inboxes, dependent: :destroy
  has_many :inboxes, through: :automation_flow_inboxes

  validates :name, presence: true
  validates :event_name, inclusion: { in: FLOW_EVENTS }
  validate :validate_deal_event
  validate :validate_active_hours
  validate :validate_jump_targets, if: -> { @steps_assigned }
  after_save { @steps_assigned = false }

  scope :active, -> { where(active: true) }

  # Steps are written through this so positions always reflect the order the builder sent,
  # regardless of the numbering the client used. Existing steps are replaced wholesale. A
  # step's canvas coordinates (position_x/position_y) are kept as sent; the builder owns
  # the layout.
  def ordered_steps=(attributes)
    @steps_assigned = true
    steps.destroy_all
    self.steps = Array(attributes).each_with_index.map do |step, index|
      step = step.respond_to?(:to_h) ? step.to_h.symbolize_keys : step
      steps.build(step.slice(:kind, :payload, :position_x, :position_y).merge(position: index))
    end
  end

  # True when the flow may start now, given its activation window. A flow with no window is
  # always active.
  def within_active_hours?(time = Time.current)
    AutomationFlows::ActiveHours.new(active_hours, account&.reporting_timezone).covers?(time)
  end

  # True when the flow may run for a message on the given inbox. A flow with no inbox rows
  # applies to every inbox; a bound flow only fires on the inboxes it lists. A subject with
  # no inbox (e.g. a deal with no conversation) only matches unbound flows.
  def applies_to_inbox?(inbox_id)
    return true if automation_flow_inboxes.empty?
    return false if inbox_id.blank?

    automation_flow_inboxes.exists?(inbox_id: inbox_id)
  end

  # The inboxes the flow is bound to, written through the builder. An empty list clears the
  # binding, which restores the account-wide default. Existing bindings are replaced whole,
  # matching how steps are written.
  def inbox_ids=(inbox_ids)
    ids = Array(inbox_ids).map(&:to_i).uniq
    automation_flow_inboxes.destroy_all
    ids.each { |inbox_id| automation_flow_inboxes.build(inbox_id: inbox_id) }
  end

  private

  # A deal flow only fires when the CRM pipeline is on for the account; without it the
  # event is never dispatched, so the flow would sit inert.
  def validate_deal_event
    return unless DEAL_EVENTS.include?(event_name)
    return if account&.feature_enabled?('crm_pipeline')

    errors.add(:event_name, 'requires the CRM pipeline feature to be enabled')
  end

  # The activation window is stored as jsonb; reject a malformed one at save time so the
  # trigger never has to defend against it.
  def validate_active_hours
    return if active_hours.blank?

    hours = active_hours.with_indifferent_access
    errors.add(:active_hours, 'days must be an array of weekday numbers') unless valid_days?(hours['days'])
    errors.add(:active_hours, 'start must be a HH:MM time') if hours['start'].present? && !valid_time?(hours['start'])
    errors.add(:active_hours, 'end must be a HH:MM time') if hours['end'].present? && !valid_time?(hours['end'])
  end

  # A goto names the step it jumps to. Checked when the steps are written, so a broken jump is
  # refused at save instead of stopping runs later with `label_not_found`. Flows saved before
  # this check still toggle and run as they did.
  def validate_jump_targets
    labels = steps.filter_map(&:label)
    missing = steps.select(&:goto?).map { |step| step.payload['label'].to_s }.reject { |target| labels.include?(target) }
    return if missing.empty?

    errors.add(:steps, "jump to a step that does not exist: #{missing.uniq.join(', ')}")
  end

  def valid_days?(days)
    days.blank? || (days.is_a?(Array) && days.all? { |day| day.to_i.between?(0, 6) })
  end

  def valid_time?(value)
    value.to_s.match?(/\A([01]\d|2[0-3]):[0-5]\d\z/)
  end
end
