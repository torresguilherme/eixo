class Public::Api::V1::ProposalPreviewsController < PublicController
  include SwitchLocale

  before_action :set_proposal, only: [:show, :pdf, :accept, :reject]

  def show
    return render_not_found if @proposal.blank?

    I18n.with_locale(validate_and_get_locale(@proposal.account.locale)) do
      render :show, layout: false
    end
  end

  def pdf
    return render_not_found if @proposal.blank?

    I18n.with_locale(validate_and_get_locale(@proposal.account.locale)) do
      send_data Proposals::PdfGenerator.new(@proposal).render,
                filename: "#{@proposal.number}.pdf",
                type: 'application/pdf',
                disposition: 'inline'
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
    @proposal = Proposal.includes(:account, :contact, :proposal_items).find_by(public_token: params[:token])
  end

  # Anyone holding the public link can record a decision once. An already
  # decided proposal keeps its status so the link cannot be flipped later, and a
  # proposal past its validity date is closed as expired instead of accepting a
  # decision the seller is no longer bound to honour.
  def decide(new_status)
    return render_not_found if @proposal.blank?

    if @proposal.validity_elapsed?
      @proposal.update!(status: :expired) if @proposal.draft? || @proposal.sent?
    elsif @proposal.draft? || @proposal.sent?
      @proposal.update!(status: new_status)
    end
    redirect_to public_proposal_path(@proposal.public_token), status: :see_other
  end

  def render_not_found
    locale = validate_and_get_locale(params[:locale].presence || ENV.fetch('DEFAULT_LOCALE', nil))
    I18n.with_locale(locale) do
      render template: 'public/api/v1/shared/not_found', layout: false,
             locals: { message: I18n.t('proposals.not_found') }, status: :not_found
    end
  end
end
