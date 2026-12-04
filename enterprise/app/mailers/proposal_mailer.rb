# Emails a proposal to a contact: a short message, the public link and the
# generated PDF. Triggered by Api::V1::Accounts::ProposalsController#email.
class ProposalMailer < ApplicationMailer
  include EmailAddressParseable

  def proposal_email(proposal, recipient_email, message = nil, subject = nil)
    return unless smtp_config_set_or_development?

    @proposal = proposal
    @account = proposal.account
    @contact_name = proposal.contact&.name
    @public_url = public_url(proposal)
    @message = message.presence || I18n.t('proposals.email.default_message', number: proposal.number, title: proposal.title)

    attach_pdf(proposal)

    send_mail_with_liquid(
      to: recipient_email,
      from: from_address,
      subject: subject.presence || I18n.t('proposals.email.subject', number: proposal.number)
    )
  end

  private

  def attach_pdf(proposal)
    attachments["#{proposal.number}.pdf"] = {
      mime_type: 'application/pdf',
      content: Proposals::PdfGenerator.new(proposal).render
    }
  end

  def public_url(proposal)
    "#{ENV.fetch('FRONTEND_URL', '')}#{proposal.public_path}"
  end

  # Shows the account name as the sender, using the email configured globally
  # (Super Admin SMTP screen or MAILER_SENDER_EMAIL) so the brand is consistent.
  def from_address
    sender = GlobalSmtpConfig.sender_email
    email = sender.present? ? parse_email(sender) : default_sender_email_address
    format_email_with_name(@account.name, email)
  end

  def liquid_locals
    super.merge(
      contact_name: @contact_name,
      message: @message,
      public_url: @public_url,
      proposal_number: @proposal.number,
      proposal_title: @proposal.title,
      view_proposal_label: I18n.t('proposals.email.view_proposal'),
      attachment_note: I18n.t('proposals.email.attachment_note')
    )
  end
end
