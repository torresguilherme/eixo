<script setup>
import { computed } from 'vue';
import { stageConditions, stageFilterOf } from 'dashboard/helper/crm/flowGraph';
import { useI18n } from 'vue-i18n';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import FlowActiveHoursEditor from './FlowActiveHoursEditor.vue';
import FlowInboxSelector from './FlowInboxSelector.vue';

// The flow-wide settings of the Salesbot editor, shown in the side panel when no block is
// selected: what starts it, when and where it runs, and the problems to fix before saving.
const props = defineProps({
  eventOptions: { type: Array, required: true },
  // Funnel stages as `{ id, name }`, for the stage-change filter.
  stages: { type: Array, default: () => [] },
  // Translated pre-save problems, `{ level, code, stepKey, text }`.
  issues: { type: Array, default: () => [] },
  // Rendered inline in the narrow layout, without the panel chrome.
  flat: { type: Boolean, default: false },
});

const emit = defineEmits(['selectStep']);
const form = defineModel({ type: Object, required: true });
const { t } = useI18n();

const active = computed({
  get: () => form.value.active,
  set: value => {
    form.value.active = value;
  },
});
// "Só quando a negociação chegar em": the stage filter of a stage-change flow.
const stageOptions = computed(() => [
  { value: '', label: t('CRM.AUTOMATIONS.EDITOR.ANY_STAGE') },
  ...props.stages.map(stage => ({
    value: String(stage.id),
    label: stage.name,
  })),
]);
const stageFilter = computed({
  get: () => {
    const id = stageFilterOf(form.value.conditions);
    return id === null ? '' : String(id);
  },
  set: value => {
    form.value.conditions = stageConditions(
      value || null,
      form.value.conditions
    );
  },
});

const stopOnAgentReply = computed({
  get: () => form.value.stopOnAgentReply,
  set: value => {
    form.value.stopOnAgentReply = value;
  },
});
</script>

<template>
  <div class="flex flex-col" :class="flat ? '' : 'min-h-0'">
    <div v-if="!flat" class="px-4 py-3 border-b border-n-weak">
      <h2 class="mb-0 text-sm font-semibold text-n-slate-12">
        {{ t('CRM.AUTOMATIONS.EDITOR.SETTINGS_TITLE') }}
      </h2>
      <span class="text-xs text-n-slate-11">{{
        t('CRM.AUTOMATIONS.EDITOR.SETTINGS_HINT')
      }}</span>
    </div>

    <div
      class="flex flex-col gap-5"
      :class="flat ? '' : 'p-4 overflow-y-auto grow'"
    >
      <section
        v-if="issues.length"
        class="flex flex-col gap-2"
        data-testid="flow-issues"
      >
        <h3 class="mb-0 text-xs font-medium text-n-slate-11">
          {{
            t(
              'CRM.AUTOMATIONS.EDITOR.ISSUES_TITLE',
              { count: issues.length },
              issues.length
            )
          }}
        </h3>
        <ul class="flex flex-col gap-1 p-0 m-0 list-none">
          <li
            v-for="(issue, index) in issues"
            :key="`${issue.code}-${issue.stepKey}-${index}`"
          >
            <button
              type="button"
              class="flex items-start w-full gap-2 px-2 py-1.5 text-xs rounded-md text-start hover:bg-n-alpha-1 focus:outline-none focus-visible:ring-2 focus-visible:ring-n-brand disabled:cursor-default disabled:hover:bg-transparent"
              :class="
                issue.level === 'error' ? 'text-n-ruby-11' : 'text-n-amber-11'
              "
              :disabled="!issue.stepKey"
              @click="emit('selectStep', issue.stepKey)"
            >
              <i class="i-lucide-triangle-alert size-3.5 mt-0.5 shrink-0" />
              <span>{{ issue.text }}</span>
            </button>
          </li>
        </ul>
      </section>

      <div class="flex flex-col gap-1">
        <label class="text-sm font-medium text-n-slate-12">{{
          t('CRM.AUTOMATIONS.FORM.EVENT')
        }}</label>
        <Select v-model="form.eventName" :options="eventOptions" />
        <p class="mb-0 text-xs text-n-slate-11">
          {{ t('CRM.AUTOMATIONS.FORM.EVENT_HINT') }}
        </p>
      </div>

      <div
        v-if="form.eventName === 'deal_stage_changed'"
        class="flex flex-col gap-1"
      >
        <label class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.AUTOMATIONS.EDITOR.STAGE_FILTER') }}
        </label>
        <Select v-model="stageFilter" :options="stageOptions" />
        <p class="mb-0 text-xs text-n-slate-11">
          {{ t('CRM.AUTOMATIONS.EDITOR.STAGE_FILTER_HINT') }}
        </p>
      </div>

      <label class="flex items-start justify-between gap-3 cursor-pointer">
        <span class="flex flex-col">
          <span class="text-sm font-medium text-n-slate-12">{{
            t('CRM.AUTOMATIONS.EDITOR.ACTIVE_LABEL')
          }}</span>
          <span class="text-xs text-n-slate-11">{{
            t('CRM.AUTOMATIONS.EDITOR.ACTIVE_HINT')
          }}</span>
        </span>
        <Switch v-model="active" />
      </label>

      <label class="flex items-start justify-between gap-3 cursor-pointer">
        <span class="flex flex-col">
          <span class="text-sm font-medium text-n-slate-12">{{
            t('CRM.AUTOMATIONS.FORM.STOP_ON_AGENT_REPLY')
          }}</span>
          <span class="text-xs text-n-slate-11">{{
            t('CRM.AUTOMATIONS.EDITOR.STOP_ON_AGENT_REPLY_HINT')
          }}</span>
        </span>
        <Switch v-model="stopOnAgentReply" />
      </label>

      <FlowActiveHoursEditor v-model="form.activeHours" />

      <FlowInboxSelector v-model="form.inboxIds" />

      <TextArea
        v-model="form.description"
        :label="t('CRM.AUTOMATIONS.FORM.DESCRIPTION')"
        :placeholder="t('CRM.AUTOMATIONS.FORM.DESCRIPTION_PLACEHOLDER')"
      />
    </div>
  </div>
</template>
