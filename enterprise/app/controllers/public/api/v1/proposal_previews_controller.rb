class Public::Api::V1::ProposalPreviewsController < PublicController
  include SwitchLocale

  CURRENCY_UNITS = { 'BRL' => 'R$', 'USD' => 'US$', 'EUR' => '€' }.freeze

  before_action :set_proposal, only: [:show, :accept, :reject]
  helper_method :currency_unit_for

  def show
    return render_not_found if @proposal.blank?

    I18n.with_locale(validate_and_get_locale(@proposal.account.locale)) do
      render :show, layout: false
    end
  end

  def accept
    decide(:accepted)
  end

  def reject
    decide(:rejected)
  end

  private

  def set_proposal
    @proposal = Proposal.includes(:account, :contact, proposal_items: :catalog_product).find_by(public_token: params[:token])
  end

  # Renders the currency as a localized symbol (R$ 500,00) instead of the ISO
  # code with an English decimal point (BRL 500.00).
  def currency_unit_for(currency)
    CURRENCY_UNITS.fetch(currency.to_s.upcase, currency.to_s)
  end

  # Anyone holding the public link can record a decision once. An already
  # decided proposal keeps its status so the link cannot be flipped later.
  def decide(new_status)
    return render_not_found if @proposal.blank?

    @proposal.update!(status: new_status) if @proposal.draft? || @proposal.sent?
    redirect_to public_proposal_path(@proposal.public_token), status: :see_other
  end

  def render_not_found
    locale = validate_and_get_locale(params[:locale].presence || ENV.fetch('DEFAULT_LOCALE', nil))
    I18n.with_locale(locale) do
      render html: "<p>#{I18n.t('proposals.not_found')}</p>".html_safe, status: :not_found
    end
  end
end
