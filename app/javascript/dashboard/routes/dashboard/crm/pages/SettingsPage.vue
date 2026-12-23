<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Draggable from 'vuedraggable';
import { useAlert } from 'dashboard/composables';
import { useOpenNewFromQuery } from 'dashboard/composables/useOpenNewFromQuery';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import {
  STAGE_COLOR_FALLBACK,
  STAGE_TYPE_I18N_KEYS,
} from 'dashboard/helper/crm/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import Label from 'dashboard/components-next/label/Label.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import PipelineFormDialog from '../components/settings/PipelineFormDialog.vue';
import StageFormDialog from '../components/settings/StageFormDialog.vue';
import LossReasonsSettings from '../components/settings/LossReasonsSettings.vue';
import GoalsSettings from '../components/settings/GoalsSettings.vue';
import DealVisibilitySettings from '../components/settings/DealVisibilitySettings.vue';
import AutoDealToggle from '../components/AutoDealToggle.vue';

const { t } = useI18n();
const pipelinesStore = useCrmPipelinesStore();

const pipelineDialogRef = ref(null);
const stageDialogRef = ref(null);
const selectedPipelineId = ref(null);
const localStages = ref([]);

const openPipelineDialog = () => pipelineDialogRef.value?.open();

useOpenNewFromQuery(openPipelineDialog);

const pipelines = computed(() => pipelinesStore.getPipelines);
const selectedPipeline = computed(
  () => pipelinesStore.getPipeline(selectedPipelineId.value) || null
);
const uiFlags = computed(() => pipelinesStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !pipelines.value.length
);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

watch(selectedPipeline, pipeline => {
  localStages.value = pipeline ? [...(pipeline.pipelineStages || [])] : [];
});

const selectPipeline = id => {
  selectedPipelineId.value = id;
  pipelinesStore.setActivePipelineId(id);
};

const initialize = async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
    return;
  }
  const pipeline = pipelinesStore.getDefaultPipeline || pipelines.value[0];
  if (pipeline) selectPipeline(pipeline.id);
};

const handlePipelineSubmit = async form => {
  try {
    if (form.id) {
      await pipelinesStore.update({ id: form.id, ...form });
      useAlert(t('CRM.SETTINGS.PIPELINE_UPDATED'));
    } else {
      const created = await pipelinesStore.create(form);
      if (created?.id) selectPipeline(created.id);
      useAlert(t('CRM.SETTINGS.PIPELINE_CREATED'));
    }
    pipelineDialogRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.SAVE_ERROR'));
  }
};

const handlePipelineDelete = async pipeline => {
  try {
    await pipelinesStore.delete(pipeline.id);
    useAlert(t('CRM.SETTINGS.PIPELINE_DELETED'));
    if (selectedPipelineId.value === pipeline.id) {
      const next = pipelinesStore.getDefaultPipeline || pipelines.value[0];
      selectPipeline(next?.id || null);
    }
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.DELETE_ERROR'));
  }
};

const handleStageSubmit = async form => {
  try {
    if (form.id) {
      await pipelinesStore.updateStage(selectedPipelineId.value, form.id, form);
      useAlert(t('CRM.SETTINGS.STAGE_UPDATED'));
    } else {
      await pipelinesStore.createStage(selectedPipelineId.value, form);
      useAlert(t('CRM.SETTINGS.STAGE_CREATED'));
    }
    stageDialogRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.SAVE_ERROR'));
  }
};

const handleStageDelete = async stage => {
  try {
    await pipelinesStore.deleteStage(selectedPipelineId.value, stage.id);
    useAlert(t('CRM.SETTINGS.STAGE_DELETED'));
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.DELETE_ERROR'));
  }
};

const handleStageReorder = async () => {
  try {
    await pipelinesStore.reorderStages(
      selectedPipelineId.value,
      localStages.value
    );
    useAlert(t('CRM.SETTINGS.REORDER_SUCCESS'));
  } catch (error) {
    // Restore the persisted order when the API rejects the change.
    localStages.value = [...(selectedPipeline.value?.pipelineStages || [])];
    useAlert(error.message || t('CRM.SETTINGS.REORDER_ERROR'));
  }
};

onMounted(initialize);
</script>

<template>
  <ModulePageLayout
    :title="t('CRM.SETTINGS.TITLE')"
    :subtitle="t('CRM.SETTINGS.SUBTITLE')"
  >
    <template #actions>
      <Button
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CRM.SETTINGS.ADD_PIPELINE')"
        @click="pipelineDialogRef?.open()"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!pipelines.length"
      :title="t('CRM.SETTINGS.EMPTY_PIPELINES')"
      :subtitle="t('CRM.SETTINGS.EMPTY_PIPELINES_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          color="blue"
          :label="t('CRM.SETTINGS.ADD_PIPELINE')"
          @click="pipelineDialogRef?.open()"
        />
      </template>
    </EmptyStateLayout>

    <div v-else class="grid grid-cols-1 gap-6 p-6 lg:grid-cols-[18rem_1fr]">
      <aside class="flex flex-col gap-2">
        <h2 class="mb-2 text-sm font-medium text-n-slate-11">
          {{ t('CRM.SETTINGS.PIPELINES') }}
        </h2>
        <ul class="flex flex-col gap-1 m-0 list-none">
          <li
            v-for="pipeline in pipelines"
            :key="pipeline.id"
            class="flex items-center gap-2 px-3 py-2 border rounded-lg cursor-pointer border-n-weak"
            :class="{
              'bg-n-alpha-2 border-n-slate-6':
                pipeline.id === selectedPipelineId,
            }"
            @click="selectPipeline(pipeline.id)"
          >
            <button
              type="button"
              class="flex flex-col flex-1 min-w-0 p-0 text-start bg-transparent border-0 rounded focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
              :aria-pressed="pipeline.id === selectedPipelineId"
              @click.stop="selectPipeline(pipeline.id)"
            >
              <span class="text-sm truncate text-n-slate-12">
                {{ pipeline.name }}
              </span>
              <span v-if="pipeline.isDefault" class="text-xs text-n-slate-11">
                {{ t('CRM.SETTINGS.DEFAULT') }}
              </span>
            </button>
            <Button
              variant="ghost"
              color="slate"
              size="xs"
              icon="i-lucide-pencil"
              :aria-label="t('CRM.COMMON.EDIT')"
              @click.stop="pipelineDialogRef?.open(pipeline)"
            />
            <ConfirmButton
              variant="ghost"
              color="slate"
              confirm-color="ruby"
              size="xs"
              icon="i-lucide-trash-2"
              :aria-label="t('CRM.COMMON.DELETE')"
              @click.stop="handlePipelineDelete(pipeline)"
            />
          </li>
        </ul>
      </aside>

      <section class="flex flex-col gap-4">
        <template v-if="selectedPipeline">
          <div class="flex flex-wrap items-start justify-between gap-3">
            <div class="flex flex-col gap-1">
              <h2 class="mb-0 text-base font-medium text-n-slate-12">
                {{ selectedPipeline.name }}
              </h2>
              <p
                v-if="selectedPipeline.description"
                class="mb-0 text-sm text-n-slate-11"
              >
                {{ selectedPipeline.description }}
              </p>
              <AutoDealToggle :pipeline="selectedPipeline" class="mt-2" />
              <p class="mb-0 text-xs text-n-slate-11">
                {{ t('CRM.AUTO_DEAL.HINT') }}
              </p>
            </div>
            <Button
              color="blue"
              size="sm"
              icon="i-lucide-plus"
              :label="t('CRM.SETTINGS.ADD_STAGE')"
              @click="stageDialogRef?.open(null, localStages.length)"
            />
          </div>

          <p
            v-if="!localStages.length"
            class="p-6 mb-0 text-sm border rounded-lg text-n-slate-11 border-n-weak"
          >
            {{ t('CRM.SETTINGS.EMPTY_STAGES') }}
          </p>

          <Draggable
            v-else
            v-model="localStages"
            item-key="id"
            handle=".crm-stage-handle"
            ghost-class="opacity-50"
            class="flex flex-col gap-2 min-h-[3rem]"
            @change="handleStageReorder"
          >
            <template #item="{ element }">
              <div
                class="flex items-center gap-3 p-3 border rounded-lg border-n-weak bg-n-solid-1"
              >
                <span
                  class="cursor-grab crm-stage-handle text-n-slate-10"
                  aria-hidden="true"
                >
                  <span class="i-lucide-grip-vertical size-4" />
                </span>
                <span
                  class="rounded-full size-3 shrink-0"
                  :style="{ background: element.color || STAGE_COLOR_FALLBACK }"
                />
                <div class="flex flex-col flex-1 min-w-0">
                  <span class="text-sm truncate text-n-slate-12">
                    {{ element.name }}
                  </span>
                  <span class="text-xs text-n-slate-10">
                    #{{ element.position }}
                    <template v-if="element.probability !== null">
                      · {{ element.probability }}%
                    </template>
                  </span>
                </div>
                <Label
                  compact
                  :label="
                    t(
                      STAGE_TYPE_I18N_KEYS[element.stageType] ||
                        'CRM.STAGE_TYPES.OPEN'
                    )
                  "
                />
                <Button
                  variant="ghost"
                  color="slate"
                  size="xs"
                  icon="i-lucide-pencil"
                  :aria-label="t('CRM.COMMON.EDIT')"
                  @click="stageDialogRef?.open(element)"
                />
                <ConfirmButton
                  variant="ghost"
                  color="slate"
                  confirm-color="ruby"
                  size="xs"
                  icon="i-lucide-trash-2"
                  :aria-label="t('CRM.COMMON.DELETE')"
                  @click="handleStageDelete(element)"
                />
              </div>
            </template>
          </Draggable>
        </template>

        <p v-else class="p-6 mb-0 text-sm text-n-slate-11">
          {{ t('CRM.SETTINGS.NO_PIPELINE_SELECTED') }}
        </p>
      </section>
    </div>

    <LossReasonsSettings
      v-if="!isLoading"
      class="px-6 pb-6 border-t pt-6 border-n-weak"
    />

    <GoalsSettings
      v-if="!isLoading"
      class="px-6 pb-6 border-t pt-6 border-n-weak"
    />

    <DealVisibilitySettings
      v-if="!isLoading"
      class="px-6 pb-6 border-t pt-6 border-n-weak"
    />

    <PipelineFormDialog
      ref="pipelineDialogRef"
      :is-submitting="isSubmitting"
      @submit="handlePipelineSubmit"
    />
    <StageFormDialog
      ref="stageDialogRef"
      :is-submitting="isSubmitting"
      :existing-names="localStages.map(stage => stage.name)"
      @submit="handleStageSubmit"
    />
  </ModulePageLayout>
</template>
