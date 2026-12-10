# Emails the event's contact a reminder ahead of the appointment. Triggered by
# Calendar::SendEventRemindersJob once the configured lead time arrives.
class CalendarEventMailer < ApplicationMailer
  def reminder(event)
    return unless smtp_config_set_or_development?

    @event = event
    @account = event.account
    @contact = event.contact

    send_mail_with_liquid(
      to: @contact.email,
      from: branded_from_address(@account.name),
      subject: I18n.t('calendar.mailer.reminder.subject', title: event.title)
    )
  end

  private

  def liquid_locals
    super.merge(
      heading: I18n.t('calendar.mailer.reminder.heading'),
      greeting: I18n.t('calendar.mailer.reminder.greeting'),
      intro_text: I18n.t('calendar.mailer.reminder.intro'),
      title_label: I18n.t('calendar.mailer.reminder.title_label'),
      event_title: @event.title,
      when_label: I18n.t('calendar.mailer.reminder.when_label'),
      event_when: formatted_starts_at,
      location_label: I18n.t('calendar.mailer.reminder.location_label'),
      event_location: @event.location,
      event_description: @event.description,
      closing: I18n.t('calendar.mailer.reminder.closing')
    )
  end

  # Renders the appointment time in the account's reporting timezone when set,
  # so the email matches the time the team sees in the agenda.
  def formatted_starts_at
    starts_at = @event.starts_at
    zone = @account.reporting_timezone
    starts_at = starts_at.in_time_zone(zone) if zone.present?
    starts_at.strftime(I18n.t('calendar.datetime_format'))
  end
end
