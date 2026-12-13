<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  PIPELINE_TEMPLATES,
  templateStages,
} from 'dashboard/helper/crm/pipelineTemplates';

// The empty funnel: pick a ready-made pipeline for the kind of business and
// start using it right away (stages can be changed later in the settings).
const props = defineProps({
  isAdmin: { type: Boolean, default: false },
});
const emit = defineEmits(['created', 'customize']);

const { t } = useI18n();
const pipelinesStore = useCrmPipelinesStore();
const creatingId = ref(null);

const stagesOf = template => templateStages(template, t);

const useTemplate = async template => {
  if (!props.isAdmin || creatingId.value) return;
  creatingId.value = template.id;
  try {
    const pipeline = await pipelinesStore.create({
      name: t(`CRM.TEMPLATES.${template.id.toUpperCase()}.PIPELINE_NAME`),
      isDefault: true,
      stages: stagesOf(template),
    });
    useAlert(t('CRM.TEMPLATES.CREATED'));
    emit('created', pipeline);
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  } finally {
    creatingId.value = null;
  }
};
</script>

<template>
  <div class="flex flex-col w-full max-w-5xl gap-6 px-6 py-10 mx-auto">
    <header class="flex flex-col items-center gap-2 text-center">
      <span
        class="flex items-center justify-center rounded-2xl size-12 bg-n-brand/10 text-n-brand"
      >
        <span class="i-lucide-kanban-square size-6" />
      </span>
      <h2 class="mb-0 text-xl font-semibold text-n-slate-12">
        {{ t('CRM.TEMPLATES.TITLE') }}
      </h2>
      <p class="max-w-xl mb-0 text-sm text-n-slate-11">
        {{
          isAdmin
            ? t('CRM.TEMPLATES.SUBTITLE')
            : t('CRM.TEMPLATES.SUBTITLE_AGENT')
        }}
      </p>
    </header>

    <div v-if="isAdmin" class="grid gap-4 md:grid-cols-2">
      <article
        v-for="template in PIPELINE_TEMPLATES"
        :key="template.id"
        class="flex flex-col gap-4 p-5 rounded-xl outline outline-1 outline-n-weak bg-n-solid-1"
      >
        <div class="flex items-start gap-3">
          <span
            class="flex items-center justify-center rounded-lg size-9 shrink-0 bg-n-alpha-2 text-n-slate-12"
          >
            <span :class="template.icon" class="size-5" />
          </span>
          <div class="flex flex-col gap-0.5">
            <h3 class="mb-0 text-base font-semibold text-n-slate-12">
              {{ t(`CRM.TEMPLATES.${template.id.toUpperCase()}.TITLE`) }}
            </h3>
            <p class="mb-0 text-sm text-n-slate-11">
              {{ t(`CRM.TEMPLATES.${template.id.toUpperCase()}.DESCRIPTION`) }}
            </p>
          </div>
        </div>
        <ol class="flex flex-wrap items-center gap-1.5 m-0 list-none">
          <li
            v-for="(stage, index) in stagesOf(template)"
            :key="index"
            class="flex items-center gap-1.5 px-2 py-0.5 text-xs rounded-full bg-n-alpha-1 text-n-slate-12"
          >
            <span
              class="rounded-full size-1.5"
              :style="{ background: stage.color }"
            />
            {{ stage.name }}
          </li>
        </ol>
        <Button
          class="self-start mt-auto"
          :label="t('CRM.TEMPLATES.USE')"
          icon="i-lucide-check"
          :is-loading="creatingId === template.id"
          :disabled="Boolean(creatingId)"
          @click="useTemplate(template)"
        />
      </article>
    </div>

    <div v-if="isAdmin" class="flex justify-center">
      <Button
        ghost
        slate
        icon="i-lucide-settings-2"
        :label="t('CRM.TEMPLATES.CUSTOM')"
        @click="emit('customize')"
      />
    </div>
  </div>
</template>
