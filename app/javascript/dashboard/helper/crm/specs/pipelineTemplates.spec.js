import { PIPELINE_TEMPLATES, templateStages } from '../pipelineTemplates';
import { buildPipelineParams } from '../dealPayload';

const t = key => key;

describe('pipelineTemplates', () => {
  it('ends every template with won and lost stages', () => {
    PIPELINE_TEMPLATES.forEach(template => {
      const stages = templateStages(template, t);
      expect(stages.at(-2)).toMatchObject({
        stageType: 'won',
        probability: 100,
      });
      expect(stages.at(-1)).toMatchObject({
        stageType: 'lost',
        probability: 0,
      });
      expect(stages.slice(0, -2).every(s => s.stageType === 'open')).toBe(true);
    });
  });

  it('sends the stages along with the new pipeline', () => {
    const stages = templateStages(PIPELINE_TEMPLATES[0], t);
    const params = buildPipelineParams({ name: 'Vendas', stages });

    expect(params.pipeline.stages[0]).toEqual({
      name: 'CRM.TEMPLATES.STAGES.NEW_LEAD',
      stage_type: 'open',
      probability: 10,
      color: '#64748B',
    });
    expect(params.pipeline.stages).toHaveLength(stages.length);
  });

  it('keeps the plain pipeline payload unchanged without stages', () => {
    expect(buildPipelineParams({ name: 'X' }).pipeline).not.toHaveProperty(
      'stages'
    );
  });
});
