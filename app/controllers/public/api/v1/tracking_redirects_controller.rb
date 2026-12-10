class Public::Api::V1::TrackingRedirectsController < PublicController
  include SwitchLocale

  def show
    link = TrackingLink.active.find_by(slug: params[:slug].to_s.downcase)
    return render_not_found if link.blank?
    return render_missing_number(link) if link.whatsapp_number.blank?

    click = create_click(link)
    redirect_to whatsapp_url(link, click.ref), allow_other_host: true
  end

  private

  def create_click(link)
    link.tracking_clicks.create!(
      account: link.account,
      tracking_campaign: link.tracking_campaign,
      ref: TrackingClick.generate_ref,
      source: pick(:utm_source, link.source),
      medium: pick(:utm_medium, link.medium),
      campaign: pick(:utm_campaign, link.campaign),
      content: pick(:utm_content, link.content),
      term: pick(:utm_term, link.term),
      gclid: pick(:gclid),
      fbclid: pick(:fbclid),
      referrer: pick(:referrer) || request.referer,
      landing: pick(:landing),
      user_agent: request.user_agent&.slice(0, 240)
    )
  end

  def pick(key, fallback = nil)
    value = params[key].presence || fallback.presence
    value&.to_s&.slice(0, 200)
  end

  def whatsapp_url(link, ref)
    message = "#{(link.message.presence || 'Olá! Quero saber mais.').strip} (cód. #{ref})"
    "https://wa.me/#{link.whatsapp_number.gsub(/\D/, '')}?text=#{CGI.escape(message)}"
  end

  def render_not_found
    render_error_message('tracking.not_found', :not_found)
  end

  def render_missing_number(link)
    render_error_message('tracking.missing_whatsapp_number', :service_unavailable, locale: link.account.locale)
  end

  def render_error_message(key, status, locale: nil)
    resolved_locale = validate_and_get_locale(locale.presence || params[:locale].presence || ENV.fetch('DEFAULT_LOCALE', nil))
    I18n.with_locale(resolved_locale) do
      render template: 'public/api/v1/shared/not_found', layout: false,
             locals: { message: I18n.t(key) }, status: status
    end
  end
end
