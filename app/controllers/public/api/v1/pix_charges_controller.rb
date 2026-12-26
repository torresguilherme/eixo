class Public::Api::V1::PixChargesController < PublicController
  include SwitchLocale

  def show
    no_store
    response.set_header('Referrer-Policy', 'no-referrer')
    @pix_charge = PixCharge.includes(:account, :contact).find_by(public_token: params[:token])
    return render_not_found if @pix_charge.blank?

    I18n.with_locale(validate_and_get_locale(@pix_charge.account.locale)) do
      render :show, layout: false
    end
  end

  private

  def render_not_found
    locale = validate_and_get_locale(params[:locale].presence || ENV.fetch('DEFAULT_LOCALE', nil))
    I18n.with_locale(locale) do
      render template: 'public/api/v1/shared/not_found', layout: false,
             locals: { message: I18n.t('pix.not_found') }, status: :not_found
    end
  end
end
