class Public::Api::V1::PixChargesController < PublicController
  include SwitchLocale

  def show
    @pix_charge = PixCharge.includes(:account, :contact).find_by(public_token: params[:token])
    return render_not_found if @pix_charge.blank?

    I18n.with_locale(validate_and_get_locale(@pix_charge.account.locale)) do
      render :show, layout: false
    end
  end

  private

  def render_not_found
    render html: '<p>Pix charge not found.</p>'.html_safe, status: :not_found
  end
end
