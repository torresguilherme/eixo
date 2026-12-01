import { setActivePinia, createPinia } from 'pinia';
import CrmPipelinesAPI from 'dashboard/api/crm/pipelines';
import CrmPipelineStagesAPI from 'dashboard/api/crm/pipelineStages';
import { useCrmPipelinesStore } from '../pipelines';

vi.mock('dashboard/api/crm/pipelines', () => ({
  default: {
    get: vi.fn(),
    show: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    delete: vi.fn(),
  },
}));

vi.mock('dashboard/api/crm/pipelineStages', () => ({
  default: {
    get: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    delete: vi.fn(),
  },
}));

vi.mock('dashboard/store/utils/api', () => ({
  throwErrorMessage: vi.fn(error => {
    throw new Error(
      error?.response?.data?.message || error?.message || 'error'
    );
  }),
}));

describe('crm pipelines store', () => {
  let store;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useCrmPipelinesStore();
  });

  describe('get', () => {
    it('camelizes nested stages and selects a default pipeline', async () => {
      CrmPipelinesAPI.get.mockResolvedValue({
        data: {
          payload: [
            {
              id: 1,
              name: 'Sales',
              is_default: true,
              pipeline_stages: [
                { id: 10, name: 'New', stage_type: 'open', position: 0 },
              ],
            },
          ],
        },
      });

      const pipelines = await store.get();

      expect(pipelines[0].pipelineStages[0]).toMatchObject({
        id: 10,
        stageType: 'open',
      });
      expect(store.getDefaultPipeline.id).toBe(1);
      expect(store.getActivePipeline.id).toBe(1);
      expect(store.getUIFlags.fetchingList).toBe(false);
    });
  });

  describe('ensureLoaded', () => {
    it('does not refetch when pipelines are already loaded', async () => {
      CrmPipelinesAPI.get.mockResolvedValue({
        data: { payload: [{ id: 1, name: 'Sales' }] },
      });
      await store.get();

      await store.ensureLoaded();

      expect(CrmPipelinesAPI.get).toHaveBeenCalledTimes(1);
    });
  });

  describe('create/update', () => {
    it('posts create params and upserts the response', async () => {
      CrmPipelinesAPI.create.mockResolvedValue({
        data: { payload: { id: 7, name: 'Renewals', is_default: false } },
      });

      const pipeline = await store.create({ name: 'Renewals' });

      expect(CrmPipelinesAPI.create).toHaveBeenCalledWith({
        pipeline: {
          name: 'Renewals',
          description: null,
          is_default: false,
        },
      });
      expect(pipeline).toMatchObject({ id: 7 });
      expect(store.getPipeline(7)).toMatchObject({ id: 7 });
    });
  });

  describe('delete', () => {
    it('removes the pipeline and clears the active id', async () => {
      CrmPipelinesAPI.get.mockResolvedValue({
        data: { payload: [{ id: 1, name: 'Sales', is_default: true }] },
      });
      CrmPipelinesAPI.delete.mockResolvedValue({ data: {} });
      await store.get();

      await store.delete(1);

      expect(CrmPipelinesAPI.delete).toHaveBeenCalledWith(1);
      expect(store.getPipelines).toHaveLength(0);
      expect(store.getActivePipeline).toBeNull();
    });
  });

  describe('stages', () => {
    it('creates a stage and reloads the pipeline', async () => {
      CrmPipelineStagesAPI.create.mockResolvedValue({ data: {} });
      CrmPipelinesAPI.show.mockResolvedValue({
        data: { payload: { id: 1, name: 'Sales', pipeline_stages: [] } },
      });

      await store.createStage(1, {
        name: 'Qualifying',
        stageType: 'open',
        probability: 20,
        color: '#fff',
      });

      expect(CrmPipelineStagesAPI.create).toHaveBeenCalledWith(1, {
        pipeline_stage: {
          name: 'Qualifying',
          stage_type: 'open',
          probability: 20,
          color: '#fff',
        },
      });
      expect(CrmPipelinesAPI.show).toHaveBeenCalledWith(1);
    });

    it('reorders only the stages whose position changed', async () => {
      CrmPipelineStagesAPI.update.mockResolvedValue({ data: {} });
      CrmPipelinesAPI.show.mockResolvedValue({
        data: { payload: { id: 1, name: 'Sales', pipeline_stages: [] } },
      });

      await store.reorderStages(1, [
        { id: 12, position: 2 },
        { id: 10, position: 0 },
        { id: 11, position: 1 },
      ]);

      expect(CrmPipelineStagesAPI.update).toHaveBeenCalledTimes(3);
      expect(CrmPipelineStagesAPI.update).toHaveBeenCalledWith(1, 12, {
        pipeline_stage: { position: 0 },
      });
      expect(CrmPipelineStagesAPI.update).toHaveBeenCalledWith(1, 10, {
        pipeline_stage: { position: 1 },
      });
      expect(CrmPipelineStagesAPI.update).toHaveBeenCalledWith(1, 11, {
        pipeline_stage: { position: 2 },
      });
      expect(store.getUIFlags.updatingItem).toBe(false);
    });

    it('skips the API when the order already matches', async () => {
      CrmPipelinesAPI.show.mockResolvedValue({
        data: { payload: { id: 1, name: 'Sales', pipeline_stages: [] } },
      });

      await store.reorderStages(1, [
        { id: 10, position: 0 },
        { id: 11, position: 1 },
      ]);

      expect(CrmPipelineStagesAPI.update).not.toHaveBeenCalled();
    });

    it('clears the loading flag when reorder fails', async () => {
      CrmPipelineStagesAPI.update.mockRejectedValue({
        response: { data: { message: 'Nope' } },
      });

      await expect(
        store.reorderStages(1, [{ id: 10, position: 5 }])
      ).rejects.toThrow('Nope');
      expect(store.getUIFlags.updatingItem).toBe(false);
    });
  });
});
