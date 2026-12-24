class Api::V1::Accounts::Catalog::CommercialRulesController < Api::V1::Accounts::BaseController
  include CatalogFeatureGate

  before_action -> { check_authorization(CommercialRule) }
  before_action :fetch_rule, only: [:show, :update, :confirm, :disable, :reject]

  rescue_from CommercialRules::Desk::Stale do
    render json: { error: 'stale', message: I18n.t('commercial_rules.errors.stale') }, status: :conflict
  end
  rescue_from CommercialRules::Desk::Invalid do |error|
    render json: { error: 'invalid', message: message_for(error.errors), errors: error.errors }, status: :unprocessable_content
  end
  rescue_from CommercialRules::Request::Invalid do |error|
    render json: { error: error.code, message: I18n.t("commercial_rules.errors.#{error.code}") }, status: :unprocessable_content
  end

  def index
    rules = Current.account.commercial_rules.includes(:revisions).order(id: :desc).to_a
    @rules = rules.reject { |rule| rule.current.nil? }
    prepare(@rules)
    @book_version = CommercialRules::Book.new(Current.account).version
  end

  def show
    prepare([@rule])
    @history = @rule.revisions.includes(:created_by, :confirmed_by, :published_by, :closed_by).order(number: :desc)
  end

  def create
    @rule = desk.save(nil, **content)
    copy_source if params[:from_rule_id].present?
    respond
  end

  def update
    @rule = desk.save(@rule, **content, lock_version: params[:lock_version])
    respond
  end

  def confirm
    @rule = desk.confirm(@rule, lock_version: params[:lock_version])
    respond
  end

  def disable
    @rule = desk.disable(@rule, lock_version: params[:lock_version])
    respond
  end

  def reject
    reason = params[:reason].presence_in(%w[outdated duplicate not_a_rule])
    @rule = desk.reject(@rule, reason: reason, lock_version: params[:lock_version])
    respond
  end

  # rules: [{ id, lock_version }], as the person was seeing them.
  def publish
    asked = params.permit(rules: [:id, :lock_version])[:rules].to_a.index_by { |entry| entry[:id].to_i }
    rules = Current.account.commercial_rules.where(id: asked.keys).order(:id).to_a
    raise ActiveRecord::RecordNotFound if rules.empty? || rules.size != asked.size

    desk.publish(rules, versions: asked.transform_values { |entry| entry[:lock_version] })
    render json: { published: rules.map(&:id) }
  end

  # The same engine and the same rules as the agent's. Nothing is written.
  def simulate
    unpublished = params[:include_unpublished].to_s == 'true'
    book = CommercialRules::Book.new(Current.account, with_unpublished: unpublished)
    situation = CommercialRules::Request.new(Current.account, simulation_params).situation
    render json: CommercialRules::Engine.new(book, situation).quote.to_h
  end

  # Reads again what the company already wrote (documents in use and the agents' texts).
  def scan
    CommercialRules::ScanJob.perform_later(Current.account)
    head :accepted
  end

  private

  def fetch_rule
    @rule = Current.account.commercial_rules.find(params[:id])
  end

  def desk
    CommercialRules::Desk.new(Current.account, Current.user)
  end

  # The terms are read field by field by CommercialRules::Terms, which drops what it does not know.
  def content
    { kind: params[:kind].to_s, name: params[:name].to_s, terms: params[:terms].respond_to?(:to_unsafe_h) ? params[:terms].to_unsafe_h : {} }
  end

  # Written from the same passage as another suggestion.
  def copy_source
    origin = Current.account.commercial_rules.find(params[:from_rule_id]).current
    @rule.reload.working.update!(source: origin.source) if origin
  end

  def simulation_params
    params.permit(:city, :date, :payment, :delivery, :installments, items: [:product_id, :variant_id, :quantity, :times], options: [], answers: {})
  end

  def respond
    @rule.reload
    prepare([@rule])
    @history = @rule.revisions.order(number: :desc)
    render :show
  end

  def prepare(rules)
    @products = Current.account.catalog_products.pluck(:id, :name).to_h
    @inactive = Current.account.catalog_products.where(active: false).pluck(:id)
    @categories = Current.account.catalog_categories.pluck(:id, :name).to_h
    in_force = Current.account.commercial_rule_revisions.published.to_a
    @clashes = rules.any? ? CommercialRules::Clashes.new(Current.account).in_force(in_force) : {}
  end

  def message_for(errors)
    first = errors.first
    I18n.t("commercial_rules.errors.#{first[:code]}", names: Array(first[:names]).to_sentence, default: I18n.t('commercial_rules.errors.invalid'))
  end
end
