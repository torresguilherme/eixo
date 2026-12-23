<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import AutomationActionInput from 'dashboard/components/widgets/AutomationActionInput.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import DurationInput from 'dashboard/components-next/input/DurationInput.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import { showActionInput } from 'dashboard/helper/automationHelper';
import FlowIfStep from './FlowIfStep.vue';
import FlowMessageStep from './FlowMessageStep.vue';

const props = defineProps({
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, default: () => () => [] },
  // The labels of the other top-level steps, so a goto can point at one of them.
  availableLabels: { type: Array, default: () => [] },
  // Whether this step may carry a name. Branch steps are not nameable.
  nameable: { type: Boolean, default: true },
  // Inside the editor's side panel: no card of its own and no move/remove buttons, which
  // the panel provides.
  embedded: { type: Boolean, default: false },
});

const emit = defineEmits(['remove', 'moveUp', 'moveDown']);

const step = defineModel({ type: Object, required: true });

// One step of a Salesbot flow: an action (reusing the action input), a wait, a message, an
// ask, an if with two branches, a goto to a named step, or an end. Waits are stored in
// minutes; the duration input offers minutes and hours. Top-level steps may carry a name
// (`label`) so a goto can jump to them; a goto's own label is its destination.
const WAIT_MINUTES = 10;
const WAIT_MAX_MINUTES = 43_200; // 30 days, matching the backend range
const WAIT_UNITS = ['MINUTES', 'HOURS'];

const { t } = useI18n();

const isWait = computed(() => step.value.kind === 'wait');
const isIf = computed(() => step.value.kind === 'if');
const isMessage = computed(() => step.value.kind === 'message');
const isAsk = computed(() => step.value.kind === 'ask');
const isGoto = computed(() => step.value.kind === 'goto');
const isEnd = computed(() => step.value.kind === 'end');
const isSurvey = computed(() => step.value.kind === 'survey');
const sendsBotMessage = computed(() => isMessage.value || isAsk.value);
// A step is nameable unless it is a goto (whose label is its target) or an end, or unless
// it is a branch step.
const isNameable = computed(
  () => props.nameable && !isGoto.value && !isEnd.value
);

const labelModel = computed({
  get: () => step.value.label ?? '',
  set: value => {
    step.value = { ...step.value, label: value };
  },
});

const gotoTarget = computed({
  get: () => step.value.payload?.label ?? '',
  set: value => {
    step.value = { ...step.value, payload: { label: value } };
  },
});

const actionModel = computed({
  get: () => (isWait.value ? {} : step.value.payload),
  set: value => {
    step.value = { ...step.value, payload: value };
  },
});

const waitMinutes = computed({
  get: () => step.value.payload?.minutes ?? WAIT_MINUTES,
  set: value => {
    step.value = { ...step.value, payload: { minutes: value } };
  },
});

const stepLabel = computed(() => {
  if (isWait.value) return t('CRM.AUTOMATIONS.STEPS.WAIT_LABEL');
  if (isAsk.value) return t('CRM.AUTOMATIONS.STEPS.ASK_LABEL');
  if (isMessage.value) return t('CRM.AUTOMATIONS.STEPS.MESSAGE_LABEL');
  if (isSurvey.value) return t('CRM.AUTOMATIONS.STEPS.SURVEY_LABEL');
  if (isGoto.value) return t('CRM.AUTOMATIONS.STEPS.GOTO_LABEL');
  if (isEnd.value) return t('CRM.AUTOMATIONS.STEPS.END_LABEL');
  return t('CRM.AUTOMATIONS.STEPS.ACTION_LABEL');
});

const stepIcon = computed(() => {
  if (isWait.value) return 'i-lucide-timer';
  if (isAsk.value) return 'i-lucide-message-circle-question';
  if (isMessage.value) return 'i-lucide-message-square';
  if (isSurvey.value) return 'i-lucide-star';
  if (isGoto.value) return 'i-lucide-corner-down-right';
  if (isEnd.value) return 'i-lucide-circle-stop';
  return 'i-lucide-zap';
});
</script>

<template>
  <FlowIfStep
    v-if="isIf"
    v-model="step"
    :action-types="actionTypes"
    :action-dropdown-values="actionDropdownValues"
    :get-condition-dropdown-values="getConditionDropdownValues"
    :embedded="embedded"
    @remove="emit('remove')"
    @move-up="emit('moveUp')"
    @move-down="emit('moveDown')"
  />

  <div
    v-else
    class="flex gap-3"
    :class="[
      embedded ? '' : 'p-3 bg-n-surface-1 border rounded-lg border-n-weak',
      isWait && !embedded ? 'border-dashed' : '',
    ]"
  >
    <div v-if="!embedded" class="flex flex-col items-center pt-1">
      <span
        class="flex items-center justify-center rounded-full size-7"
        :class="
          isWait ? 'bg-n-amber-3 text-n-amber-11' : 'bg-n-blue-3 text-n-blue-11'
        "
      >
        <Icon :icon="stepIcon" class="size-4" />
      </span>
    </div>

    <div class="flex-1 min-w-0 space-y-2">
      <div class="flex items-center justify-between gap-2">
        <span class="text-xs font-medium text-n-slate-11">
          {{ stepLabel }}
        </span>
        <div v-if="!embedded" class="flex items-center gap-1">
          <Button
            icon="i-lucide-chevron-up"
            slate
            xs
            faded
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.MOVE_UP')"
            @click="emit('moveUp')"
          />
          <Button
            icon="i-lucide-chevron-down"
            slate
            xs
            faded
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.MOVE_DOWN')"
            @click="emit('moveDown')"
          />
          <Button
            icon="i-lucide-trash-2"
            ruby
            xs
            faded
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.REMOVE')"
            @click="emit('remove')"
          />
        </div>
      </div>

      <div v-if="isWait" class="flex items-center gap-2">
        <span class="text-sm text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.STEPS.WAIT_FOR') }}
        </span>
        <DurationInput
          v-model="waitMinutes"
          :min="WAIT_MINUTES"
          :max="WAIT_MAX_MINUTES"
          :units="WAIT_UNITS"
        />
      </div>

      <FlowMessageStep
        v-else-if="sendsBotMessage"
        v-model="step"
        :is-ask="isAsk"
      />

      <div v-else-if="isGoto" class="flex flex-col gap-2">
        <span class="text-sm text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.STEPS.GOTO_TO') }}
        </span>
        <select
          v-model="gotoTarget"
          class="w-full px-2 text-sm rounded-md border-0 outline outline-1 outline-n-weak h-9 bg-n-surface-1 text-n-slate-12"
        >
          <option value="">
            {{ $t('CRM.AUTOMATIONS.STEPS.GOTO_PLACEHOLDER') }}
          </option>
          <option v-for="label in availableLabels" :key="label" :value="label">
            {{ label }}
          </option>
        </select>
      </div>

      <span v-else-if="isEnd" class="text-sm text-n-slate-11">
        {{ $t('CRM.AUTOMATIONS.STEPS.END_HINT') }}
      </span>

      <span v-else-if="isSurvey" class="text-sm text-n-slate-11">
        {{ $t('CRM.AUTOMATIONS.STEPS.SURVEY_HINT') }}
      </span>

      <AutomationActionInput
        v-else
        v-model="actionModel"
        :action-types="actionTypes"
        :dropdown-values="actionDropdownValues(actionModel?.action_name)"
        :show-action-input="
          showActionInput(actionTypes, actionModel?.action_name)
        "
      />

      <Input
        v-if="isNameable"
        v-model="labelModel"
        :label="$t('CRM.AUTOMATIONS.STEPS.NAME_LABEL')"
        :placeholder="$t('CRM.AUTOMATIONS.STEPS.NAME_PLACEHOLDER')"
        class="mt-1"
      />
    </div>
  </div>
</template>
