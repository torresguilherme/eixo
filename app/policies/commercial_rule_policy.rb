# Team members see the company's conditions and can simulate them. Saying what the company
# charges (writing, confirming, publishing, turning off) belongs to administrators.
class CommercialRulePolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    member?
  end

  def simulate?
    member?
  end

  %w[create update confirm publish disable reject scan].each do |action|
    define_method("#{action}?") { @account_user.administrator? }
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
