# Lista os nichos de CRM disponíveis e aplica o preset escolhido à conta.
#
# O catálogo (`Crm::NicheCatalog`) é carregado de config/niches.yml e não depende
# do enterprise. A aplicação do preset usa o `Crm::NicheSetupService`, que só
# existe com o enterprise carregado (o CRM/funil é enterprise); sem ele o
# endpoint responde 422 em vez de quebrar.
class Api::V1::Accounts::NichesController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?
  before_action :ensure_niche_setup_available, only: [:apply]

  def index
    render json: {
      payload: Crm::NicheCatalog.serialize_all(locale),
      meta: { current_niche: current_niche }
    }
  end

  def apply
    niche = Crm::NicheCatalog.find(params[:key])
    return render_invalid_niche if niche.blank?

    Crm::NicheSetupService.new(Current.account, niche['key']).perform

    render json: { payload: { key: niche['key'], applied: true } }
  end

  private

  def locale
    Current.account.locale
  end

  def current_niche
    Current.account.custom_attributes['niche']
  end

  def render_invalid_niche
    render json: { error: 'Invalid niche' }, status: :unprocessable_entity
  end

  def ensure_niche_setup_available
    return if defined?(Crm::NicheSetupService)

    render json: { error: 'CRM niches are not available on this installation' }, status: :unprocessable_entity
  end
end
