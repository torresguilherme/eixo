import { buildTemplatePayload } from '../templatePayload';

describe('proposals templatePayload', () => {
  it('sends a blank position as 0 instead of null', () => {
    const { proposal_template: payload } = buildTemplatePayload({
      name: 'Modelo',
      kind: 'proposal',
      position: '',
    });

    expect(payload.position).toBe(0);
  });

  it('coerces the position and maps the optional fields', () => {
    const { proposal_template: payload } = buildTemplatePayload({
      name: 'Modelo',
      kind: 'document',
      body: 'Conteúdo',
      active: false,
      position: '3',
    });

    expect(payload).toEqual({
      name: 'Modelo',
      kind: 'document',
      body: 'Conteúdo',
      active: false,
      position: 3,
    });
  });
});
