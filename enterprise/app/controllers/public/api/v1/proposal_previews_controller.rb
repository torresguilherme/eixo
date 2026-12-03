class Public::Api::V1::ProposalPreviewsController < PublicController
  include SwitchLocale

  def show
    @proposal = Proposal.includes(:account, :contact, proposal_items: :catalog_product).find_by(public_token: params[:token])
    return render_not_found if @proposal.blank?

    I18n.with_locale(validate_and_get_locale(@proposal.account.locale)) do
      render :show, layout: false
    end
  end

  private

  def render_not_found
    locale = validate_and_get_locale(params[:locale].presence || ENV.fetch('DEFAULT_LOCALE', nil))
    I18n.with_locale(locale) do
      render html: "<p>#{I18n.t('proposals.not_found')}</p>".html_safe, status: :not_found
    end
  end
end
