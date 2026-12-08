/* global axios */
import ApiClient from '../ApiClient';

// The Kanban board is a pipeline sub-resource, so the base resource is
// `pipelines` and every call appends the pipeline id and `board`.
class CrmPipelineBoardAPI extends ApiClient {
  constructor() {
    super('pipelines', { accountScoped: true });
  }

  get(pipelineId, params = {}) {
    return axios.get(`${this.url}/${pipelineId}/board`, { params });
  }
}

export default new CrmPipelineBoardAPI();
