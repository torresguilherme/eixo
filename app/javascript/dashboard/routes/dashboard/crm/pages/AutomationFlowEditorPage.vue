<script setup>
import {
  computed,
  nextTick,
  onBeforeUnmount,
  onMounted,
  reactive,
  ref,
  watch,
} from 'vue';
import { onBeforeRouteLeave, useRoute, useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useWindowSize } from '@vueuse/core';
import { useAlert } from 'dashboard/composables';
import { useAccount } from 'dashboard/composables/useAccount';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import useAutomationValues from 'dashboard/composables/useAutomationValues';
import { useCrmAutomationFlowsStore } from 'dashboard/stores/crm/automationFlows';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { AUTOMATION_ACTION_TYPES } from 'dashboard/routes/dashboard/settings/automation/constants';
import { flowEventOptions } from 'dashboard/helper/crm/flowEvents';
import { flowTemplates } from 'dashboard/helper/crm/flowTemplates';
import {
  defaultAddStepOptions,
  nextStepKey,
  normalizeActiveHours,
} from 'dashboard/helper/crm/automationFlowPayload';
import {
  duplicateStep,
  flowIssues,
  stageConditions,
  stageFilterOf,
} from 'dashboard/helper/crm/flowGraph';

import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import FlowCanvas from '../components/automations/FlowCanvas.vue';
import FlowInspector from '../components/automations/FlowInspector.vue';
import FlowSettingsPanel from '../components/automations/FlowSettingsPanel.vue';
import FlowStepsEditor from '../components/automations/FlowStepsEditor.vue';
import FlowTestDialog from '../components/automations/FlowTestDialog.vue';

// The Salesbot editor, on its own page so the drawing has the whole screen. The canvas shows
// the flow; the side panel edits the selected block, or the flow's settings when nothing is
// selected. Nothing is stored until Salvar; leaving with changes asks first.
const route = useRoute();
const router = useRouter();
const store = useStore();
const { t } = useI18n();
const { accountId, currentAccount } = useAccount();
const flowsStore = useCrmAutomationFlowsStore();
const pipelinesStore = useCrmPipelinesStore();
const isFeatureEnabled = useMapGetter('accounts/isFeatureEnabledonAccount');
const { width: windowWidth } = useWindowSize();

const CANVAS_MIN_WIDTH = 1024;
const HISTORY_LIMIT = 100;

const flowId = computed(() =>
  route.params.flowId ? Number(route.params.flowId) : null
);
const isNew = computed(() => !flowId.value);
const useCanvas = computed(() => windowWidth.value >= CANVAS_MIN_WIDTH);

const isLoading = ref(true);
const notFound = ref(false);
const isSaving = ref(false);
const showErrors = ref(false);
const selectedKey = ref(null);
const canvasRef = ref(null);
const testDialogRef = ref(null);
const leaveDialogRef = ref(null);
const pendingRoute = ref(null);
const templatesDismissed = ref(false);
let leaveConfirmed = false;

const form = reactive({
  name: '',
  description: '',
  eventName: 'deal_created',
  active: true,
  stopOnAgentReply: true,
  activeHours: normalizeActiveHours(),
  inboxIds: [],
  // Trigger conditions. The editor manages only the stage filter; any other condition
  // (set through the API) is kept as it is.
  conditions: [],
  steps: [],
});

const snapshot = () => JSON.stringify(form);
const savedSnapshot = ref('');
const isDirty = computed(
  () => !isLoading.value && snapshot() !== savedSnapshot.value
);

// A new flow is never "saved" until the first Salvar, even before any edit.
const saveState = computed(() => {
  if (isDirty.value) {
    return { label: t('CRM.AUTOMATIONS.EDITOR.UNSAVED'), dot: 'bg-n-amber-9' };
  }
  if (isNew.value) {
    return {
      label: t('CRM.AUTOMATIONS.EDITOR.NOT_SAVED_YET'),
      dot: 'bg-n-slate-8',
    };
  }
  return { label: t('CRM.AUTOMATIONS.EDITOR.SAVED'), dot: 'bg-n-teal-9' };
});

// ── Options shared with the step forms ─────────────────────────────────────────────────
const showProposals = computed(() =>
  isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.PROPOSALS)
);
const eventOptions = computed(() =>
  flowEventOptions(t).filter(
    option =>
      option.value !== 'proposal_unanswered' ||
      showProposals.value ||
      option.value === form.eventName
  )
);
const triggerLabel = computed(
  () =>
    eventOptions.value.find(option => option.value === form.eventName)?.label ||
    ''
);
const actionTypes = computed(() =>
  AUTOMATION_ACTION_TYPES.map(action => ({
    ...action,
    label: t(`AUTOMATION.ACTIONS.${action.label}`),
  }))
);
const stages = computed(() =>
  pipelinesStore.getPipelines.flatMap(pipeline =>
    (pipeline.pipelineStages || []).map(stage => ({
      id: stage.id,
      name: `${pipeline.name} · ${stage.name}`,
    }))
  )
);
const { getActionDropdownValues, getConditionDropdownValues } =
  useAutomationValues({ stages });

const availableTemplates = computed(() =>
  flowTemplates.filter(template => {
    if (!template.segments) return true;
    const segment = currentAccount.value?.custom_attributes?.segment;
    return (
      template.segments.includes(segment) &&
      (template.eventName !== 'proposal_unanswered' || showProposals.value)
    );
  })
);
const showTemplates = computed(
  () =>
    isNew.value &&
    !form.steps.length &&
    !templatesDismissed.value &&
    useCanvas.value
);

// ── Pre-save checks ─────────────────────────────────────────────────────────────────────
// Other active flows that start on the same event: their messages reach the contact at the
// same time as this flow's, and a reply answers only one of the questions.
const sameEventFlows = computed(() =>
  form.active
    ? flowsStore.getFlows.filter(
        flow =>
          flow.active &&
          flow.id !== flowId.value &&
          flow.eventName === form.eventName
      )
    : []
);

const issues = computed(() => {
  const list = flowIssues(form.steps, {
    eventName: form.eventName,
    conditions: form.conditions,
  }).map(issue => ({
    ...issue,
    text: t(`CRM.AUTOMATIONS.EDITOR.ISSUES.${issue.code}`),
  }));
  if (sameEventFlows.value.length) {
    list.push({
      level: 'warning',
      code: 'SAME_EVENT',
      stepKey: null,
      text: t('CRM.AUTOMATIONS.EDITOR.ISSUES.SAME_EVENT', {
        names: sameEventFlows.value.map(flow => flow.name).join(', '),
      }),
    });
  }
  return list;
});
const errorCount = computed(
  () => issues.value.filter(issue => issue.level === 'error').length
);
const issueLevels = computed(() =>
  issues.value.reduce((levels, issue) => {
    if (issue.stepKey && levels[issue.stepKey] !== 'error')
      levels[issue.stepKey] = issue.level;
    return levels;
  }, {})
);
const nameError = computed(() =>
  showErrors.value && !form.name.trim() ? t('CRM.COMMON.REQUIRED') : ''
);

// ── Selection ───────────────────────────────────────────────────────────────────────────
const selectedIndex = computed(() =>
  form.steps.findIndex(step => step.stepKey === selectedKey.value)
);
const selectedStep = computed({
  get: () => form.steps[selectedIndex.value] || null,
  set: value => {
    const list = [...form.steps];
    list[selectedIndex.value] = value;
    form.steps = list;
  },
});
const selectedIssues = computed(() =>
  issues.value.filter(issue => issue.stepKey === selectedKey.value)
);
const availableLabels = computed(() =>
  form.steps.map(step => step.label).filter(label => !!label)
);

const removeSelected = () => {
  form.steps = form.steps.filter(step => step.stepKey !== selectedKey.value);
  selectedKey.value = null;
};
const duplicateSelected = () => {
  const result = duplicateStep(form.steps, selectedKey.value);
  form.steps = result.steps;
  selectedKey.value = result.key;
};
const moveSelected = delta => {
  const from = selectedIndex.value;
  const to = from + delta;
  if (from === -1 || to < 0 || to >= form.steps.length) return;
  const list = [...form.steps];
  [list[from], list[to]] = [list[to], list[from]];
  form.steps = list;
};

// ── Undo / redo ─────────────────────────────────────────────────────────────────────────
// Snapshots of the whole form, taken once edits settle so a drag is a single step.
const history = ref([]);
const historyIndex = ref(-1);
let applyingHistory = false;
let historyTimer = null;

const recordHistory = () => {
  const current = snapshot();
  if (history.value[historyIndex.value] === current) return;
  const kept = history.value.slice(0, historyIndex.value + 1);
  kept.push(current);
  history.value = kept.slice(-HISTORY_LIMIT);
  historyIndex.value = history.value.length - 1;
};

watch(
  () => snapshot(),
  () => {
    if (applyingHistory || isLoading.value) return;
    clearTimeout(historyTimer);
    historyTimer = setTimeout(recordHistory, 350);
  }
);

const applySnapshot = value => {
  applyingHistory = true;
  Object.assign(form, JSON.parse(value));
  if (!form.steps.some(step => step.stepKey === selectedKey.value))
    selectedKey.value = null;
  nextTick(() => {
    applyingHistory = false;
  });
};
const canUndo = computed(() => historyIndex.value > 0);
const canRedo = computed(() => historyIndex.value < history.value.length - 1);
const undo = () => {
  clearTimeout(historyTimer);
  recordHistory();
  if (!canUndo.value) return;
  historyIndex.value -= 1;
  applySnapshot(history.value[historyIndex.value]);
};
const redo = () => {
  if (!canRedo.value) return;
  historyIndex.value += 1;
  applySnapshot(history.value[historyIndex.value]);
};

const isTyping = target =>
  target?.closest?.('input, textarea, select, [contenteditable="true"]');

const onKeydown = event => {
  const mod = event.ctrlKey || event.metaKey;
  if (mod && event.key.toLowerCase() === 's') {
    event.preventDefault();
    // eslint-disable-next-line no-use-before-define
    save();
    return;
  }
  if (isTyping(event.target)) return;
  if (mod && event.key.toLowerCase() === 'z') {
    event.preventDefault();
    if (event.shiftKey) redo();
    else undo();
  } else if (mod && event.key.toLowerCase() === 'y') {
    event.preventDefault();
    redo();
  } else if (
    (event.key === 'Delete' || event.key === 'Backspace') &&
    selectedKey.value
  ) {
    event.preventDefault();
    removeSelected();
  } else if (event.key === 'Escape') {
    selectedKey.value = null;
  }
};

// ── Load ────────────────────────────────────────────────────────────────────────────────
const fillForm = flow => {
  form.name = flow?.name || '';
  form.description = flow?.description || '';
  form.eventName = flow?.eventName || 'deal_created';
  form.active = flow ? flow.active !== false : false;
  form.stopOnAgentReply = flow?.stopOnAgentReply !== false;
  form.activeHours = normalizeActiveHours(flow?.activeHours);
  form.inboxIds = [...(flow?.inboxIds || [])];
  form.conditions = JSON.parse(JSON.stringify(flow?.conditions || []));
  form.steps = (flow?.steps || []).map(step => ({
    stepKey: step.stepKey || nextStepKey(),
    kind: step.kind,
    label: step.label || '',
    positionX: step.positionX ?? null,
    positionY: step.positionY ?? null,
    payload: JSON.parse(JSON.stringify(step.payload || {})),
  }));
};

const markSaved = () => {
  savedSnapshot.value = snapshot();
  history.value = [savedSnapshot.value];
  historyIndex.value = 0;
};

// Only the flow blocks the canvas. Stages and inboxes feed the step and settings forms,
// which update on their own when they arrive.
const load = async () => {
  isLoading.value = true;
  notFound.value = false;
  pipelinesStore.get().catch(() => {});
  store.dispatch('inboxes/get').catch(() => {});
  try {
    // The list also feeds the same-event warning, so a new flow loads it too.
    if (
      !flowsStore.getFlows.length ||
      (flowId.value && !flowsStore.getFlowById(flowId.value))
    ) {
      await flowsStore.get();
    }
    const flow = flowId.value ? flowsStore.getFlowById(flowId.value) : null;
    if (flowId.value && !flow) notFound.value = true;
    fillForm(flow);
  } catch (error) {
    useAlert(error.message || t('CRM.AUTOMATIONS.LOAD_ERROR'));
  } finally {
    isLoading.value = false;
    markSaved();
  }
};

// A template tied to a funnel stage starts filtered on the account's matching stage, when
// there is one; otherwise the settings panel warns that any stage change starts it. The
// funnels load in the background, so the stage is picked once they are in.
let pendingTemplateStage = null;
const pickTemplateStage = async template => {
  if (!template.stagePattern) return;
  await pipelinesStore.ensureLoaded().catch(() => {});
  if (form.eventName !== template.eventName || stageFilterOf(form.conditions))
    return;
  const stage = stages.value.find(option =>
    template.stagePattern.test(option.name)
  );
  if (stage) form.conditions = stageConditions(stage.id, form.conditions);
};

const applyTemplate = template => {
  form.name = t(template.nameKey);
  form.eventName = template.eventName;
  form.steps = template.build(t);
  form.conditions = [];
  form.active = false;
  form.stopOnAgentReply = template.eventName !== 'proposal_unanswered';
  templatesDismissed.value = true;
  // Saving waits for this, so a quick Salvar cannot store the flow without its stage.
  pendingTemplateStage = pickTemplateStage(template);
};

// ── Save ────────────────────────────────────────────────────────────────────────────────
const payload = () => ({
  id: flowId.value,
  name: form.name.trim(),
  description: form.description,
  eventName: form.eventName,
  active: form.active,
  stopOnAgentReply: form.stopOnAgentReply,
  activeHours: form.activeHours,
  inboxIds: form.inboxIds,
  conditions: form.conditions,
  steps: form.steps,
});

const save = async () => {
  if (isSaving.value) return null;
  isSaving.value = true;
  await pendingTemplateStage;
  isSaving.value = false;
  showErrors.value = true;
  if (!form.name.trim() || errorCount.value) {
    // The problems are listed in the settings panel, so show it.
    selectedKey.value = null;
    useAlert(t('CRM.AUTOMATIONS.EDITOR.FIX_BEFORE_SAVE'));
    return null;
  }
  isSaving.value = true;
  try {
    const saved = flowId.value
      ? await flowsStore.update(flowId.value, payload())
      : await flowsStore.create(payload());
    if (!saved) return null;
    fillForm(saved);
    markSaved();
    showErrors.value = false;
    useAlert(
      t(flowId.value ? 'CRM.AUTOMATIONS.UPDATED' : 'CRM.AUTOMATIONS.CREATED')
    );
    if (!flowId.value) {
      leaveConfirmed = true;
      await router.replace({
        name: 'crm_automations_edit',
        params: { accountId: route.params.accountId, flowId: saved.id },
      });
      leaveConfirmed = false;
    }
    return saved;
  } catch (error) {
    useAlert(error.message || t('CRM.AUTOMATIONS.SAVE_ERROR'));
    return null;
  } finally {
    isSaving.value = false;
  }
};

// The test runs on the stored flow, so unsaved changes are saved first.
const test = async () => {
  if (isDirty.value || isNew.value) {
    const saved = await save();
    if (!saved) return;
  }
  testDialogRef.value?.open({ ...payload(), id: flowId.value });
};

// ── Leaving ─────────────────────────────────────────────────────────────────────────────
const backToList = () =>
  router.push({
    name: 'crm_automations_index',
    params: { accountId: route.params.accountId },
  });

onBeforeRouteLeave(to => {
  if (leaveConfirmed || !isDirty.value) return true;
  pendingRoute.value = to;
  leaveDialogRef.value?.open();
  return false;
});

const discardAndLeave = () => {
  leaveConfirmed = true;
  leaveDialogRef.value?.close();
  router.push(pendingRoute.value || { name: 'crm_automations_index' });
};

const onBeforeUnload = event => {
  if (!isDirty.value) return;
  event.preventDefault();
  event.returnValue = '';
};

watch(flowId, (value, previous) => {
  // Saving a new flow swaps the route to its id; the form already holds it.
  if (previous === null && value) return;
  load();
});

onMounted(() => {
  load();
  window.addEventListener('keydown', onKeydown);
  window.addEventListener('beforeunload', onBeforeUnload);
});
onBeforeUnmount(() => {
  clearTimeout(historyTimer);
  window.removeEventListener('keydown', onKeydown);
  window.removeEventListener('beforeunload', onBeforeUnload);
});
</script>

<template>
  <section
    class="flex flex-col w-full h-full min-h-0 overflow-hidden bg-n-surface-1"
  >
    <header
      class="flex flex-wrap items-center gap-2 px-4 py-2 border-b shrink-0 sm:px-6 min-h-14 border-n-weak"
    >
      <Button
        icon="i-lucide-arrow-left"
        color="slate"
        variant="ghost"
        size="sm"
        :aria-label="t('CRM.AUTOMATIONS.EDITOR.BACK')"
        :title="t('CRM.AUTOMATIONS.EDITOR.BACK')"
        @click="backToList"
      />
      <div class="flex flex-col min-w-0 grow basis-48">
        <label for="flow-name" class="sr-only">{{
          t('CRM.AUTOMATIONS.FORM.NAME')
        }}</label>
        <input
          id="flow-name"
          v-model="form.name"
          type="text"
          class="reset-base w-full max-w-md !mb-0 px-2 py-1 -mx-2 text-base font-semibold bg-transparent border-0 rounded-md text-n-slate-12 hover:bg-n-alpha-1 focus:bg-n-alpha-black2 focus:outline-none focus-visible:ring-2 focus-visible:ring-n-brand"
          :placeholder="t('CRM.AUTOMATIONS.FORM.NAME_PLACEHOLDER')"
          :aria-invalid="!!nameError"
        />
        <span v-if="nameError" class="text-xs text-n-ruby-11">{{
          nameError
        }}</span>
      </div>

      <span
        v-if="!isLoading && !notFound"
        class="flex items-center gap-1.5 text-xs text-n-slate-11"
        role="status"
        data-testid="flow-save-state"
      >
        <span class="rounded-full size-2" :class="saveState.dot" />
        {{ saveState.label }}
      </span>
      <span
        v-if="!isLoading && !notFound"
        class="px-2 py-0.5 text-xs rounded-md"
        :class="
          form.active
            ? 'bg-n-teal-3 text-n-teal-11'
            : 'bg-n-alpha-2 text-n-slate-11'
        "
      >
        {{
          form.active
            ? t('CRM.AUTOMATIONS.FORM.ACTIVE')
            : t('CRM.AUTOMATIONS.FORM.INACTIVE')
        }}
      </span>

      <div class="flex items-center gap-1">
        <Button
          icon="i-lucide-undo-2"
          color="slate"
          variant="ghost"
          size="sm"
          :disabled="!canUndo"
          :aria-label="t('CRM.AUTOMATIONS.EDITOR.UNDO')"
          :title="t('CRM.AUTOMATIONS.EDITOR.UNDO')"
          @click="undo"
        />
        <Button
          icon="i-lucide-redo-2"
          color="slate"
          variant="ghost"
          size="sm"
          :disabled="!canRedo"
          :aria-label="t('CRM.AUTOMATIONS.EDITOR.REDO')"
          :title="t('CRM.AUTOMATIONS.EDITOR.REDO')"
          @click="redo"
        />
      </div>
      <Button
        :label="
          isDirty || isNew
            ? t('CRM.AUTOMATIONS.EDITOR.SAVE_AND_TEST')
            : t('CRM.AUTOMATIONS.TEST.BUTTON')
        "
        icon="i-lucide-play"
        color="slate"
        variant="faded"
        size="sm"
        :disabled="isLoading || notFound"
        @click="test"
      />
      <Button
        :label="t('CRM.AUTOMATIONS.EDITOR.SAVE')"
        color="blue"
        size="sm"
        :is-loading="isSaving"
        :disabled="isLoading || notFound"
        @click="save"
      />
    </header>

    <div v-if="isLoading" class="flex items-center justify-center grow">
      <Spinner />
    </div>

    <div
      v-else-if="notFound"
      class="flex flex-col items-center justify-center gap-3 grow"
    >
      <p class="mb-0 text-sm text-n-slate-11">
        {{ t('CRM.AUTOMATIONS.EDITOR.NOT_FOUND') }}
      </p>
      <Button
        :label="t('CRM.AUTOMATIONS.EDITOR.BACK')"
        color="slate"
        size="sm"
        @click="backToList"
      />
    </div>

    <div v-else-if="useCanvas" class="flex min-h-0 grow">
      <div class="relative min-w-0 grow">
        <FlowCanvas
          ref="canvasRef"
          v-model="form.steps"
          v-model:selected="selectedKey"
          :action-types="actionTypes"
          :add-options="defaultAddStepOptions"
          :trigger-label="triggerLabel"
          :issue-levels="issueLevels"
        />

        <div
          v-if="showTemplates"
          class="absolute inset-0 flex items-center justify-center p-6 pointer-events-none"
        >
          <div
            class="flex flex-col w-full max-w-xl gap-3 p-5 border rounded-xl shadow-md pointer-events-auto bg-n-surface-2 border-n-weak"
          >
            <div>
              <h2 class="mb-1 text-sm font-semibold text-n-slate-12">
                {{ t('CRM.AUTOMATIONS.TEMPLATES.LABEL') }}
              </h2>
              <p class="mb-0 text-sm text-n-slate-11">
                {{ t('CRM.AUTOMATIONS.EDITOR.TEMPLATES_HINT') }}
              </p>
            </div>
            <div class="grid gap-2 sm:grid-cols-2">
              <button
                v-for="template in availableTemplates"
                :key="template.key"
                type="button"
                class="flex items-start gap-2 p-3 border border-solid rounded-lg text-start bg-n-surface-1 border-n-weak hover:border-n-brand focus:outline-none focus-visible:ring-2 focus-visible:ring-n-brand"
                @click="applyTemplate(template)"
              >
                <i
                  :class="template.icon"
                  class="mt-0.5 size-4 shrink-0 text-n-slate-11"
                />
                <span class="flex flex-col min-w-0">
                  <span class="text-sm font-medium text-n-slate-12">{{
                    t(template.titleKey)
                  }}</span>
                  <span class="text-xs text-n-slate-11">{{
                    t(template.subtitleKey)
                  }}</span>
                </span>
              </button>
            </div>
            <Button
              :label="t('CRM.AUTOMATIONS.EDITOR.START_BLANK')"
              color="slate"
              variant="ghost"
              size="sm"
              class="self-start"
              @click="templatesDismissed = true"
            />
          </div>
        </div>
      </div>

      <aside
        class="flex flex-col border-s w-[22rem] shrink-0 border-n-weak bg-n-surface-2"
        :aria-label="t('CRM.AUTOMATIONS.EDITOR.PANEL')"
      >
        <FlowInspector
          v-if="selectedStep"
          :key="selectedKey"
          v-model="selectedStep"
          :index="selectedIndex"
          :total="form.steps.length"
          :action-types="actionTypes"
          :action-dropdown-values="getActionDropdownValues"
          :get-condition-dropdown-values="getConditionDropdownValues"
          :available-labels="availableLabels"
          :issues="selectedIssues"
          class="h-full"
          @duplicate="duplicateSelected"
          @remove="removeSelected"
          @move="moveSelected"
          @close="selectedKey = null"
        />
        <FlowSettingsPanel
          v-else
          v-model="form"
          :event-options="eventOptions"
          :stages="stages"
          :issues="issues"
          class="h-full"
          @select-step="selectedKey = $event"
        />
      </aside>
    </div>

    <div v-else class="flex flex-col gap-5 p-4 overflow-y-auto grow">
      <p
        class="flex items-start gap-2 p-3 mb-0 text-sm rounded-lg bg-n-alpha-1 text-n-slate-11"
      >
        <i class="i-lucide-monitor mt-0.5 size-4 shrink-0" />
        {{ t('CRM.AUTOMATIONS.EDITOR.NARROW_NOTICE') }}
      </p>
      <FlowSettingsPanel
        v-model="form"
        :event-options="eventOptions"
        :stages="stages"
        :issues="issues"
        flat
      />
      <div class="flex flex-col gap-2">
        <h2 class="mb-0 text-sm font-semibold text-n-slate-12">
          {{ t('CRM.AUTOMATIONS.FORM.STEPS') }}
        </h2>
        <FlowStepsEditor
          v-model="form.steps"
          :action-types="actionTypes"
          :action-dropdown-values="getActionDropdownValues"
          :get-condition-dropdown-values="getConditionDropdownValues"
        />
      </div>
    </div>

    <FlowTestDialog ref="testDialogRef" />

    <Dialog
      ref="leaveDialogRef"
      type="alert"
      :title="t('CRM.AUTOMATIONS.EDITOR.LEAVE_TITLE')"
      :description="t('CRM.AUTOMATIONS.EDITOR.LEAVE_DESCRIPTION')"
      :confirm-button-label="t('CRM.AUTOMATIONS.EDITOR.LEAVE_CONFIRM')"
      :cancel-button-label="t('CRM.AUTOMATIONS.EDITOR.LEAVE_CANCEL')"
      @confirm="discardAndLeave"
    />
  </section>
</template>
