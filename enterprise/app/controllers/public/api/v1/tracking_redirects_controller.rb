class Public::Api::V1::TrackingRedirectsController < PublicController
  def show
    link = TrackingLink.active.find_by(slug: params[:slug].to_s.downcase)
    return render_not_found if link.blank?

    click = create_click(link)
    return render_missing_number if link.whatsapp_number.blank?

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
    render html: '<p>Link not found.</p>'.html_safe, status: :not_found
  end

  def render_missing_number
    render html: '<p>WhatsApp destination is not configured for this link.</p>'.html_safe,
           status: :service_unavailable
  end
end
