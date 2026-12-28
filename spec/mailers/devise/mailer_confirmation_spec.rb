# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Devise::Mailer do
  let(:account) { create(:account, locale: 'pt_BR') }
  let(:user) { create(:user, account: account) }
  let(:mailer) { described_class.with(account: account) }

  def action_url(part)
    Nokogiri::HTML(part.body.decoded).at_css('a[href*="/auth/"]')['href']
  end

  it 'sends confirmation instructions in both formats' do
    user.update!(confirmed_at: nil)
    message = mailer.confirmation_instructions(user, 'qa-confirmation')
    url = action_url(message.html_part)

    expect(message).to be_multipart
    expect(message.to).to contain_exactly(user.email)
    expect(message.reply_to).to contain_exactly(Mail::Address.new(Devise.mailer_sender).address)
    expect(message.html_part.body.decoded).to include('Confirme seu e-mail')
    expect(message.text_part.body.decoded).not_to match(/<!doctype|<html/i)
    expect(url).to include('/auth/confirmation?confirmation_token=qa-confirmation')
    expect(message.text_part.body.decoded).to include(url)
  end

  it 'escapes the inviter and uses a single valid invitation token for both alternatives' do
    inviter = create(:user, :administrator, account: account, name: 'Equipe <script>alert(1)</script>')
    user.account_users.find_by!(account: account).update!(inviter: inviter)
    user.update!(confirmed_at: nil)
    message = mailer.confirmation_instructions(user, 'qa-confirmation')

    html = message.html_part.body.decoded
    url = action_url(message.html_part)
    raw_token = Rack::Utils.parse_query(URI.parse(url).query).fetch('reset_password_token')

    expect(url).to include('/auth/password/edit')
    expect(message.text_part.body.decoded).to include(url)
    expect(user.reload.reset_password_token).to eq(Devise.token_generator.digest(User, :reset_password_token, raw_token))
    expect(html).to include(CGI.escapeHTML(inviter.name), 'Aceitar convite')
    expect(html).not_to include(inviter.name)
  end

  it 'uses the reconfirmation destination when an existing account changes email' do
    user.update!(email: 'new-address@example.test')
    message = mailer.confirmation_instructions(user, 'qa-reconfirmation')
    url = action_url(message.html_part)

    expect(message.html_part.body.decoded).to include('Confirme seu novo e-mail', 'new-address@example.test')
    expect(url).to include('/auth/confirmation?confirmation_token=qa-reconfirmation')
    expect(message.text_part.body.decoded).to include(url)
  end

  it 'uses sign-in for an already confirmed account' do
    message = mailer.confirmation_instructions(user, nil)
    url = action_url(message.html_part)

    expect(message.html_part.body.decoded).to include('Sua conta está pronta')
    expect(url).to end_with('/auth/sign_in')
    expect(message.text_part.body.decoded).to include(url)
  end
end
