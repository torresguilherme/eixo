# == Schema Information
#
# Table name: custom_filters
#
#  id          :bigint           not null, primary key
#  filter_type :integer          default("conversation"), not null
#  lock_version :integer          default(0), not null
#  name        :string           not null
#  query       :jsonb            not null
#  shared      :boolean          default(FALSE), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  account_id  :bigint           not null
#  user_id     :bigint           not null
#
# Indexes
#
#  index_custom_filters_on_account_id  (account_id)
#  index_custom_filters_on_user_id     (user_id)
#
class CustomFilter < ApplicationRecord
  CRM_TYPES = %w[contact deal company].freeze
  CONTACT_SORTS = %w[email name phone_number last_activity_at created_at company_name city country].freeze
  MAX_SHARED_PER_TYPE = 100

  belongs_to :user
  belongs_to :account

  enum :filter_type, { conversation: 0, contact: 1, report: 2, deal: 3, company: 4 }, validate: true
  scope :visible_to, ->(user) { where(shared: false, user: user).or(where(shared: true)) }

  validates :name, presence: true, length: { maximum: 255 }, if: :crm_view?
  validate :validate_number_of_filters, on: :create
  validate :validate_shared_view, if: :shared?
  validate :validate_crm_presentation, if: :crm_view?
  validates :query, deal_view_query: true, if: :deal?
  validates :query, company_view_query: true, if: :company?
  after_create_commit :invalidate_filtered_unread_count_create
  after_update_commit :invalidate_filtered_unread_count_update
  after_destroy_commit :invalidate_filtered_unread_count_destroy

  def validate_number_of_filters
    return unless account
    return unless account.custom_filters.where(user_id: user_id).offset(Limits::MAX_CUSTOM_FILTERS_PER_USER - 1).exists?

    errors.add :account_id, I18n.t('errors.custom_filters.number_of_records')
  end

  def crm_view?
    filter_type.in?(CRM_TYPES)
  end

  private

  def validate_shared_view
    errors.add(:shared, :invalid) unless crm_view?
    return unless account && will_save_change_to_shared?
    return unless account.custom_filters.where(filter_type: filter_type, shared: true).offset(MAX_SHARED_PER_TYPE - 1).exists?

    errors.add(:shared, :invalid)
  end

  def validate_crm_presentation
    return errors.add(:query, :invalid) unless query.is_a?(Hash)

    presentation = query.stringify_keys
    validate_contact_sort(presentation['sort']) if contact? && presentation.key?('sort')
    validate_column_preferences(presentation['columns']) if presentation.key?('columns')
  end

  def validate_contact_sort(sort)
    return if sort.is_a?(String) && sort.delete_prefix('-').in?(CONTACT_SORTS)

    errors.add(:query, :invalid)
  end

  def validate_column_preferences(columns)
    return if columns.is_a?(Array) && columns.size <= 100 && columns.uniq == columns && columns.all?(String) &&
              columns.all? { |key| key.match?(/\A[\w:-]{1,128}\z/) }

    errors.add(:query, :invalid)
  end

  def invalidate_filtered_unread_count_create
    filtered_count_invalidator.custom_filter_created!(self)
  end

  def invalidate_filtered_unread_count_update
    filtered_count_invalidator.custom_filter_updated!(self)
  end

  def invalidate_filtered_unread_count_destroy
    filtered_count_invalidator.custom_filter_destroyed!(self)
  end

  def filtered_count_invalidator
    ::Conversations::UnreadCounts::FilteredCountInvalidator.new(account)
  end
end
