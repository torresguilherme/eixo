class Api::V1::Accounts::Deals::BulkEditsController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate

  def create
    authorize(Deal, :update?)
    authorize(Deal, :move?) if bulk_params[:operation] == 'stage'

    edit = CrmPipeline::Deals::BulkEdit.new(account_user: Current.account_user, payload: bulk_params.to_h)
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.invalid_bulk_edit')) unless edit.valid?

    render json: { payload: edit.perform }
  end

  private

  def bulk_params
    @bulk_params ||= params.require(:bulk_edit).permit(:operation, :value, records: [:id, :revision])
  end
end
