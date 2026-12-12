# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Devise::Mailer' do
  describe 'confirmation_instructions with Enterprise features' do
    let(:account) { create(:account) }
    let!(:confirmable_user) { create(:user, inviter: inviter_val, account: account) }
    let(:inviter_val) { nil }
    let(:mail) { Devise::Mailer.confirmation_instructions(confirmable_user, confirmable_user.confirmation_token, {}) }
    let(:mail_body) { CGI.unescapeHTML(mail.body.to_s) }
    let(:brand_name) { GlobalConfig.get_value('BRAND_NAME').presence || 'EIXO' }

    before do
      confirmable_user.update!(confirmed_at: nil)
      confirmable_user.send(:generate_confirmation_token)
    end

    context 'when brand name is intentionally blank' do
      before do
        InstallationConfig.find_or_initialize_by(name: 'BRAND_NAME').update!(value: '')
        GlobalConfig.clear_cache
      end

      after { GlobalConfig.clear_cache }

      it 'preserves the blank brand override' do
        expect(mail_body).not_to include('Chatwoot')
        expect(mail_body).not_to include('EIXO')
      end
    end

    context 'with SAML enabled account' do
      let(:saml_settings) { create(:account_saml_settings, account: account) }

      before { saml_settings }

      context 'when user has no inviter' do
        it 'shows standard welcome message without SSO references' do
          expect(mail_body).to include('Confirme seu e-mail para começar')
          expect(mail_body).to include('Só precisamos confirmar seu endereço de e-mail para você começar a usar sua conta.')
          expect(mail_body).not_to include('Single Sign-On (SSO)')
        end

        it 'shows the standard confirmation CTA' do
          expect(mail_body).to include('Confirmar minha conta')
        end

        it 'shows confirmation link' do
          expect(mail.body).to include("app/auth/confirmation?confirmation_token=#{confirmable_user.confirmation_token}")
        end
      end

      context 'when user has inviter and SAML is enabled' do
        let(:inviter_val) { create(:user, :administrator, skip_confirmation: true, account: account) }

        it 'mentions SSO invitation' do
          expect(mail_body).to include("Você foi convidado para a equipe #{account.name}")
          expect(mail_body).to include("#{inviter_val.name} convidou você para acessar a equipe #{account.name} no #{brand_name}.")
        end

        it 'explains SSO authentication' do
          expect(mail_body).to include('Sua empresa usa login único (SSO), então você não precisa criar uma senha separada.')
        end

        it 'does not show standard invitation message' do
          expect(mail_body).not_to include('invited you to join')
          expect(mail_body).not_to include('Accept invitation')
        end

        it 'directs to SSO portal instead of password reset' do
          expect(mail_body).to include('Use o portal de SSO da sua empresa')
          expect(mail.body).not_to include('app/auth/password/edit')
        end
      end

      context 'when user is already confirmed and has inviter' do
        let(:inviter_val) { create(:user, :administrator, skip_confirmation: true, account: account) }

        before do
          confirmable_user.confirm
        end

        it 'shows SSO login instructions' do
          expect(mail_body).to include('Seu acesso está pronto')
          expect(mail_body).to include('Entre com o SSO da sua empresa')
          expect(mail_body).to include('Use o portal de login único (SSO) da sua empresa para acessar')
          expect(mail.body).not_to include('/auth/sign_in')
        end
      end

      context 'when user updates email on SAML account' do
        let(:inviter_val) { create(:user, :administrator, skip_confirmation: true, account: account) }

        before do
          confirmable_user.update!(email: 'updated@example.com')
        end

        it 'still shows confirmation link for email verification' do
          expect(mail_body).to include('Confirme seu novo endereço de e-mail')
          expect(mail.body).to include('app/auth/confirmation?confirmation_token')
          expect(confirmable_user.unconfirmed_email.blank?).to be false
        end
      end

      context 'when user is already confirmed with no inviter' do
        before do
          confirmable_user.confirm
        end

        it 'shows SSO login instructions instead of regular login' do
          expect(mail_body).to include('Seu acesso está pronto')
          expect(mail_body).to include('Entre com o SSO da sua empresa')
          expect(mail.body).not_to include('/auth/sign_in')
        end
      end
    end

    context 'when account does not have SAML enabled' do
      context 'when user has inviter' do
        let(:inviter_val) { create(:user, :administrator, skip_confirmation: true, account: account) }

        it 'shows standard invitation without SSO references' do
          expect(mail_body).to include("Você foi convidado para a equipe #{account.name}")
          expect(mail_body).to include("#{inviter_val.name} convidou você para a equipe #{account.name} no")
          expect(mail_body).not_to include('Single Sign-On (SSO)')
          expect(mail_body).not_to include("Use your organization's SSO portal")
        end

        it 'shows password reset link' do
          expect(mail.body).to include('app/auth/password/edit')
        end
      end

      context 'when user has no inviter' do
        it 'shows the standard confirmation state' do
          expect(mail_body).to include('Confirme seu e-mail para começar')
          expect(mail_body).to include('Só precisamos confirmar seu endereço de e-mail para você começar a usar sua conta.')
          expect(mail_body).to include('Confirmar minha conta')
        end

        it 'shows confirmation link' do
          expect(mail.body).to include("app/auth/confirmation?confirmation_token=#{confirmable_user.confirmation_token}")
        end
      end

      context 'when user is already confirmed' do
        let(:inviter_val) { create(:user, :administrator, skip_confirmation: true, account: account) }

        before do
          confirmable_user.confirm
        end

        it 'shows regular login link' do
          expect(mail_body).to include('Sua conta está pronta')
          expect(mail.body).to include('/auth/sign_in')
          expect(mail_body).not_to include('SSO portal')
        end
      end

      context 'when user updates email' do
        before do
          confirmable_user.update!(email: 'updated@example.com')
        end

        it 'shows confirmation link for email verification' do
          expect(mail_body).to include('Confirme seu novo endereço de e-mail')
          expect(mail.body).to include('app/auth/confirmation?confirmation_token')
          expect(confirmable_user.unconfirmed_email.blank?).to be false
        end
      end
    end
  end
end
