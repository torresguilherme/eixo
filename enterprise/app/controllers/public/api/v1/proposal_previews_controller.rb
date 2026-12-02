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
    render html: '<p>Proposal not found.</p>'.html_safe, status: :not_found
  end
end
