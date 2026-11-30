/* global axios */
import ApiClient from '../ApiClient';

// Stages are nested under their pipeline, so the base resource is `pipelines`
// and every call appends the pipeline id and `pipeline_stages`.
class CrmPipelineStagesAPI extends ApiClient {
  constructor() {
    super('pipelines', { accountScoped: true });
  }

  get(pipelineId) {
    return axios.get(`${this.url}/${pipelineId}/pipeline_stages`);
  }

  create(pipelineId, data) {
    return axios.post(`${this.url}/${pipelineId}/pipeline_stages`, data);
  }

  update(pipelineId, id, data) {
    return axios.patch(`${this.url}/${pipelineId}/pipeline_stages/${id}`, data);
  }

  delete(pipelineId, id) {
    return axios.delete(`${this.url}/${pipelineId}/pipeline_stages/${id}`);
  }
}

export default new CrmPipelineStagesAPI();
