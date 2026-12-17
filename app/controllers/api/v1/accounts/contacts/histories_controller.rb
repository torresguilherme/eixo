# The contact's unified history (CrmPipeline::Contacts::HistoryService),
# paged with an opaque cursor: pass back `next_cursor` as `before`.
class Api::V1::Accounts::Contacts::HistoriesController < Api::V1::Accounts::Contacts::BaseController
  def show
    authorize @contact, :show?
    scope = CrmPipeline::Contacts::Scope.new(account_user: Current.account_user, contact: @contact)
    result = CrmPipeline::Contacts::HistoryService.new(
      scope: scope, cursor: params[:before], per_page: params[:per_page], categories: categories, deal_id: params[:deal_id]
    ).perform
    render json: { payload: result[:events], meta: { next_cursor: result[:next_cursor] } }
  end

  private

  def categories
    list = Array(params[:categories].presence&.split(',')) & CrmPipeline::Contacts::HistoryService::CATEGORIES
    list.presence
  end
end
