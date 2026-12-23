<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import FlowStepRow from './FlowStepRow.vue';

// The side panel of the Salesbot editor for the selected block: the full step form, plus
// duplicate and delete. The step form is the same one the list editor uses.
const props = defineProps({
  index: { type: Number, required: true },
  total: { type: Number, required: true },
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, required: true },
  availableLabels: { type: Array, default: () => [] },
  // Translated pre-save problems of this step.
  issues: { type: Array, default: () => [] },
});

const emit = defineEmits(['duplicate', 'remove', 'move', 'close']);
const step = defineModel({ type: Object, required: true });
const { t } = useI18n();

const position = computed(() =>
  t('CRM.AUTOMATIONS.EDITOR.STEP_POSITION', {
    index: props.index + 1,
    total: props.total,
  })
);
</script>

<template>
  <div class="flex flex-col min-h-0">
    <div
      class="flex items-center justify-between gap-2 px-4 py-3 border-b border-n-weak"
    >
      <div class="flex flex-col min-w-0">
        <h2 class="mb-0 text-sm font-semibold text-n-slate-12">
          {{ t('CRM.AUTOMATIONS.EDITOR.STEP_TITLE') }}
        </h2>
        <span class="text-xs text-n-slate-11">{{ position }}</span>
      </div>
      <Button
        icon="i-lucide-x"
        color="slate"
        variant="ghost"
        size="xs"
        :aria-label="t('CRM.AUTOMATIONS.EDITOR.CLOSE_PANEL')"
        :title="t('CRM.AUTOMATIONS.EDITOR.CLOSE_PANEL')"
        @click="emit('close')"
      />
    </div>

    <div class="flex flex-col gap-3 p-4 overflow-y-auto grow">
      <ul v-if="issues.length" class="flex flex-col gap-1 p-0 m-0 list-none">
        <li
          v-for="issue in issues"
          :key="issue.code"
          class="flex items-start gap-2 text-xs"
          :class="
            issue.level === 'error' ? 'text-n-ruby-11' : 'text-n-amber-11'
          "
        >
          <i class="i-lucide-triangle-alert size-3.5 mt-0.5 shrink-0" />
          {{ issue.text }}
        </li>
      </ul>

      <FlowStepRow
        v-model="step"
        :action-types="actionTypes"
        :action-dropdown-values="actionDropdownValues"
        :get-condition-dropdown-values="getConditionDropdownValues"
        :available-labels="availableLabels"
        embedded
        @remove="emit('remove')"
        @move-up="emit('move', -1)"
        @move-down="emit('move', 1)"
      />
    </div>

    <div class="flex items-center gap-2 px-4 py-3 border-t border-n-weak">
      <Button
        :label="t('CRM.AUTOMATIONS.EDITOR.DUPLICATE')"
        icon="i-lucide-copy"
        color="slate"
        variant="faded"
        size="sm"
        @click="emit('duplicate')"
      />
      <ConfirmButton
        :label="t('CRM.AUTOMATIONS.EDITOR.DELETE_STEP')"
        :confirm-label="t('CRM.AUTOMATIONS.EDITOR.DELETE_STEP_CONFIRM')"
        icon="i-lucide-trash-2"
        color="ruby"
        variant="faded"
        size="sm"
        @click="emit('remove')"
      />
    </div>
  </div>
</template>
