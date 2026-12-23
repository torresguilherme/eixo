# Dates of a finance entry in the company's own time zone. A paid entry belongs to the day
# the money moved; an open one, to the day it is due.
module FinanceTransactionDates
  extend ActiveSupport::Concern
  include AccountTimeZoneHelper

  class_methods do
    # `start_date` and `end_date` are days in `zone`; either may be nil.
    def in_period(start_date, end_date, zone)
      return all if start_date.nil? && end_date.nil?

      from = start_date && zone.local(start_date.year, start_date.month, start_date.day)
      upto = end_date && zone.local(end_date.year, end_date.month, end_date.day).end_of_day
      settled = where(status: :paid, paid_at: from..upto)
      settled.or(where.not(status: :paid).where(due_date: start_date..end_date))
    end

    def overdue(today)
      planned.where(due_date: ...today)
    end

    def not_overdue(today)
      planned.where(due_date: [nil, today..])
    end
  end

  included do
    before_validation :apply_paid_on
    validate :payment_date_is_valid
  end

  def paid_on
    paid_at&.in_time_zone(time_zone)&.to_date
  end

  # The day of the payment, as a person knows it ("2026-12-10"), without a time. It is read
  # on validation: the company, which gives the time zone, may be assigned after it.
  def paid_on=(value)
    @paid_on_input = value.presence
  end

  def overdue?
    planned? && due_date.present? && due_date < local_today
  end

  def local_today
    Time.current.in_time_zone(time_zone).to_date
  end

  private

  def apply_paid_on
    return if @paid_on_input.nil?

    date = Date.iso8601(@paid_on_input.to_s)
    @paid_on_input = nil
    return if date == paid_on

    self.paid_at = date == local_today ? Time.current : time_zone.local(date.year, date.month, date.day, 12)
  rescue Date::Error
    @invalid_paid_on = true
  end

  def time_zone
    @time_zone ||= account_time_zone(account)
  end

  def payment_date_is_valid
    return errors.add(:paid_on, I18n.t('errors.date_range.invalid')) if @invalid_paid_on
    return unless paid? && will_save_change_to_paid_at? && paid_at.present?

    errors.add(:paid_on, I18n.t('finance.transactions.paid_in_the_future')) if paid_on > local_today
  end
end
