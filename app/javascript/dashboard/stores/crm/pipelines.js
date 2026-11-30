import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmPipelinesAPI from 'dashboard/api/crm/pipelines';
import CrmPipelineStagesAPI from 'dashboard/api/crm/pipelineStages';
import {
  buildPipelineParams,
  buildPipelineStageParams,
} from 'dashboard/helper/crm/dealPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizePipeline = data =>
  camelcaseKeys(data || {}, { deep: true, stopPaths: ['custom_attributes'] });

export const useCrmPipelinesStore = defineStore('crmPipelines', {
  state: () => ({
    records: [],
    activePipelineId: null,
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
    },
  }),

  getters: {
    getPipelines: state => state.records,
    getPipeline: state => id =>
      state.records.find(pipeline => pipeline.id === Number(id)) || null,
    getActivePipeline() {
      return (
        this.records.find(pipeline => pipeline.id === this.activePipelineId) ||
        null
      );
    },
    getDefaultPipeline: state =>
      state.records.find(pipeline => pipeline.isDefault) ||
      state.records[0] ||
      null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    setActivePipelineId(id) {
      this.activePipelineId = id ? Number(id) : null;
    },

    upsertPipeline(pipeline) {
      const index = this.records.findIndex(record => record.id === pipeline.id);
      if (index === -1) this.records.push(pipeline);
      else this.records[index] = pipeline;
    },

    async get() {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CrmPipelinesAPI.get();
        this.records = camelizePipeline(data.payload || []);
        this.setActivePipelineId(
          this.activePipelineId || this.getDefaultPipeline?.id
        );
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    async ensureLoaded() {
      if (this.records.length) return this.records;
      return this.get();
    },

    async show(id) {
      this.setUIFlag({ fetchingItem: true });
      try {
        const { data } = await CrmPipelinesAPI.show(id);
        const pipeline = camelizePipeline(data.payload);
        this.upsertPipeline(pipeline);
        return pipeline;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingItem: false });
      }
    },

    async create(form) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await CrmPipelinesAPI.create(
          buildPipelineParams(form)
        );
        const pipeline = camelizePipeline(data.payload);
        this.upsertPipeline(pipeline);
        return pipeline;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update({ id, ...form }) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await CrmPipelinesAPI.update(
          id,
          buildPipelineParams(form)
        );
        const pipeline = camelizePipeline(data.payload);
        this.upsertPipeline(pipeline);
        return pipeline;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await CrmPipelinesAPI.delete(id);
        this.records = this.records.filter(record => record.id !== Number(id));
        if (this.activePipelineId === Number(id)) {
          this.setActivePipelineId(null);
        }
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },

    async createStage(pipelineId, form) {
      try {
        await CrmPipelineStagesAPI.create(
          pipelineId,
          buildPipelineStageParams(form)
        );
        return await this.show(pipelineId);
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async updateStage(pipelineId, id, form) {
      try {
        await CrmPipelineStagesAPI.update(
          pipelineId,
          id,
          buildPipelineStageParams(form)
        );
        return await this.show(pipelineId);
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async deleteStage(pipelineId, id) {
      try {
        await CrmPipelineStagesAPI.delete(pipelineId, id);
        return await this.show(pipelineId);
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    // There is no bulk reorder endpoint, so we persist only the stages whose
    // position changed and refresh the pipeline once at the end.
    async reorderStages(pipelineId, stages) {
      this.setUIFlag({ updatingItem: true });
      try {
        await Promise.all(
          stages.map((stage, index) =>
            stage.position === index
              ? null
              : CrmPipelineStagesAPI.update(pipelineId, stage.id, {
                  pipeline_stage: { position: index },
                })
          )
        );
        return await this.show(pipelineId);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },
  },
});
