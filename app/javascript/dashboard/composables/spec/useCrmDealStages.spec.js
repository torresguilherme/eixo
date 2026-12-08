import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useCrmDealStages } from '../useCrmDealStages';
import CrmPipelinesAPI from 'dashboard/api/crm/pipelines';

const featureState = vi.hoisted(() => ({ enabled: new Set() }));

vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    isCloudFeatureEnabled: feature => featureState.enabled.has(feature),
  }),
}));

vi.mock('dashboard/api/crm/pipelines', () => ({
  default: { get: vi.fn() },
}));

describe('useCrmDealStages', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    featureState.enabled = new Set();
  });

  it('does not fetch when the CRM pipeline feature is off', async () => {
    const { stages, load } = useCrmDealStages();

    await load();

    expect(CrmPipelinesAPI.get).not.toHaveBeenCalled();
    expect(stages.value).toEqual([]);
  });

  it('flattens the pipeline stages when the CRM pipeline feature is on', async () => {
    featureState.enabled.add('crm_pipeline');
    CrmPipelinesAPI.get.mockResolvedValue({
      data: {
        payload: [
          {
            name: 'Sales',
            pipeline_stages: [
              { id: 1, name: 'Qualify' },
              { id: 2, name: 'Propose' },
            ],
          },
        ],
      },
    });

    const { stages, load } = useCrmDealStages();
    await load();

    expect(stages.value).toEqual([
      { id: 1, name: 'Sales · Qualify' },
      { id: 2, name: 'Sales · Propose' },
    ]);
  });

  it('keeps an empty list when the request fails', async () => {
    featureState.enabled.add('crm_pipeline');
    CrmPipelinesAPI.get.mockRejectedValue(new Error('boom'));

    const { stages, load } = useCrmDealStages();
    await load();

    expect(stages.value).toEqual([]);
  });
});
