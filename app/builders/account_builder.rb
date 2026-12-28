# frozen_string_literal: true

class AccountBuilder
  include CustomExceptions::Account
  pattr_initialize [:account_name, :email!, :confirmed, :user, :user_full_name, :user_password, :super_admin, :locale, :hosted_demo]

  def perform
    if @user.nil?
      validate_email
      @new_user = build_user
      validate_user
    end
    ActiveRecord::Base.transaction do
      @account = create_account
      @user = create_and_link_user
    end
    [@user, @account]
  rescue StandardError => e
    Rails.logger.debug e.inspect
    raise e
  end

  def validate_web_signup!
    validate_email
    candidate = build_user
    raise ActiveRecord::RecordInvalid, candidate unless candidate.valid?(:web_signup)

    account = build_account
    raise ActiveRecord::RecordInvalid, account unless account.valid?
  end

  private

  def user_full_name
    # the empty string ensures that not-null constraint is not violated
    @user_full_name || ''
  end

  def account_name
    # the empty string ensures that not-null constraint is not violated
    @account_name || ''
  end

  def validate_email
    Account::SignUpEmailValidationService.new(@email).perform
  end

  def validate_user
    return unless User.exists?(email: @email.strip.downcase)

    if @new_user
      @new_user.valid?
      @new_user.errors.delete(:email, :taken)
      raise ActiveRecord::RecordInvalid, @new_user if @new_user.errors.any?
    end

    raise UserExists.new(email: @email)
  end

  def create_account
    account = build_account
    account.save!
    Current.account = account
  end

  def build_account
    attributes = { 'onboarding_step' => @hosted_demo ? 'completed' : 'account_details' }
    attributes[HostedDemo::MARKER] = true if @hosted_demo

    Account.new(
      name: account_name,
      locale: I18n.locale,
      custom_attributes: attributes
    )
  end

  def create_and_link_user
    if @user.present? || create_user
      link_user_to_account(@user, @account)
      @user
    else
      raise UserErrors.new(errors: @user.errors)
    end
  end

  def link_user_to_account(user, account)
    AccountUser.create!(
      account_id: account.id,
      user_id: user.id,
      role: AccountUser.roles['administrator']
    )
  end

  def create_user
    @user = @new_user || build_user
    @user.confirm if @confirmed
    @user.save!
  end

  def build_user
    user = User.new(email: @email.strip.downcase,
                    password: user_password,
                    password_confirmation: user_password,
                    name: user_full_name)
    user.type = 'SuperAdmin' if @super_admin
    user
  end
end
