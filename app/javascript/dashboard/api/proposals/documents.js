/* global axios */
import ApiClient from '../ApiClient';

const appendFormData = (formData, key, value) => {
  if (value === undefined || value === null || value === '') return;
  if (
    value instanceof File ||
    value instanceof Blob ||
    typeof value !== 'object'
  ) {
    formData.append(key, value);
    return;
  }
  Object.entries(value).forEach(([nestedKey, nestedValue]) =>
    appendFormData(formData, `${key}[${nestedKey}]`, nestedValue)
  );
};

// The endpoint accepts JSON for text-only documents and multipart/form-data
// once a file is attached, so the body shape changes with the presence of a
// `file` attribute.
const buildDocumentPayload = ({ file, ...attributes }) => {
  if (!file) return { proposal_document: attributes };

  const formData = new FormData();
  [...Object.entries(attributes), ['file', file]].forEach(([key, value]) =>
    appendFormData(formData, `proposal_document[${key}]`, value)
  );
  return formData;
};

const multipartConfig = payload =>
  payload instanceof FormData
    ? { headers: { 'Content-Type': 'multipart/form-data' } }
    : undefined;

class ProposalDocumentsAPI extends ApiClient {
  constructor() {
    super('proposals/documents', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }

  create(data) {
    const payload = buildDocumentPayload(data);
    return axios.post(this.url, payload, multipartConfig(payload));
  }

  update(id, data) {
    const payload = buildDocumentPayload(data);
    return axios.patch(`${this.url}/${id}`, payload, multipartConfig(payload));
  }
}

export default new ProposalDocumentsAPI();
