# What a commercial condition says, in one of its versions.
#
# suggested  found in a document or in the agent's texts; nobody checked it
# draft      written or edited by a person, still open
# confirmed  a person said it is right; not in use yet
# published  in use by the agent and the simulator
# archived   was in use and gave place to a newer revision
# disabled   was in use and was turned off
# rejected   a person said it is not a condition (or is out of date)
#
# Only a published revision takes part in a calculation given to a customer. Once out of the
# working states the content never changes: a new revision is made instead.
class CommercialRuleRevision < ApplicationRecord
  STATUSES = %w[suggested draft confirmed published archived disabled rejected].freeze
  WORKING = %w[suggested draft confirmed].freeze
  CONTENT = %w[kind name terms].freeze

  belongs_to :account
  belongs_to :commercial_rule
  belongs_to :created_by, class_name: 'User', optional: true
  belongs_to :confirmed_by, class_name: 'User', optional: true
  belongs_to :published_by, class_name: 'User', optional: true
  belongs_to :closed_by, class_name: 'User', optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :kind, inclusion: { in: ->(_) { CommercialRules::Kinds::ALL } }, allow_nil: true
  validates :name, length: { maximum: 120 }
  validate :same_account
  validate :content_is_final, on: :update

  scope :published, -> { where(status: 'published') }
  scope :working, -> { where(status: WORKING) }

  STATUSES.each { |name| define_method("#{name}?") { status == name } }

  def working?
    status.in?(WORKING)
  end

  private

  def same_account
    errors.add(:commercial_rule, 'must belong to the same account') if commercial_rule && commercial_rule.account_id != account_id
  end

  def content_is_final
    return if status_in_database.in?(%w[suggested draft confirmed])

    errors.add(:base, :invalid) if CONTENT.any? { |attribute| attribute_changed?(attribute) }
  end
end
