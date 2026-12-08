<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import { useCrmAutomationFlowsStore } from 'dashboard/stores/crm/automationFlows';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';

// A dry-run panel for the Salesbot editor: it runs the flow as currently edited against a
// chosen deal and shows the path it would take, step by step, without sending anything or
// changing any deal. It is an overlay rather than a nested <dialog> so it can sit inside the
// editor's own dialog form without nesting forms.
const emit = defineEmits(['close']);

const { t } = useI18n();
const flowsStore = useCrmAutomationFlowsStore();
const dealsStore = useCrmDealsStore();

const isOpen = ref(false);
const isRunning = ref(false);
const dealId = ref('');
const result = ref(null);
// The flow (the dialog's live form) being tested; captured when the panel opens.
const flow = ref(null);

const deals = computed(() => dealsStore.getDeals || []);
const dealOptions = computed(() => [
  { value: '', label: t('CRM.AUTOMATIONS.TEST.NO_DEAL') },
  ...deals.value.map(deal => ({ value: deal.id, label: deal.name })),
]);

const open = sourceFlow => {
  flow.value = sourceFlow;
  result.value = null;
  dealId.value = '';
  isOpen.value = true;
  // The deal picker needs the account's deals; loading them here keeps the editor from
  // depending on the list page having fetched them.
  dealsStore.get().catch(() => {});
};

const close = () => {
  isOpen.value = false;
  emit('close');
};

// An unsaved draft is saved first, since the endpoint works on a stored flow; a saved flow is
// updated so the test reflects the current edits.
const persistFlow = async () => {
  if (flow.value.id) return flowsStore.update(flow.value.id, flow.value);
  return flowsStore.create(flow.value);
};

// Runs the dry-run and keeps its trace for the panel.
const run = async () => {
  if (!flow.value?.name?.trim() || !flow.value?.steps?.length) return;

  isRunning.value = true;
  result.value = null;
  try {
    const saved = await persistFlow();
    if (saved) {
      result.value = await flowsStore.simulate(
        saved.id,
        dealId.value ? Number(dealId.value) : undefined
      );
    }
  } finally {
    isRunning.value = false;
  }
};

// The trace rows with a translated outcome label and the step's own label for context.
const traceRows = computed(() =>
  (result.value?.trace || []).map((entry, index) => ({
    ...entry,
    index: index + 1,
    outcomeLabel: t(
      `CRM.AUTOMATIONS.TEST.OUTCOMES.${entry.outcome.toUpperCase()}`
    ),
  }))
);

defineExpose({ open, close });
</script>

<template>
  <div
    v-show="isOpen"
    class="absolute inset-0 z-40 flex justify-end"
    :class="isOpen ? 'bg-n-alpha-black1' : 'pointer-events-none'"
    @click.self="close"
  >
    <div
      class="flex flex-col w-96 h-full gap-4 p-5 overflow-y-auto bg-n-surface-1 border-s border-n-weak"
    >
      <div class="flex items-center justify-between gap-2">
        <h3 class="mb-0 text-base font-medium text-n-slate-12">
          {{ t('CRM.AUTOMATIONS.TEST.TITLE') }}
        </h3>
        <Button
          icon="i-lucide-x"
          variant="ghost"
          color="slate"
          xs
          type="button"
          :aria-label="t('DIALOG.BUTTONS.CLOSE')"
          @click="close"
        />
      </div>

      <p class="mb-0 text-xs text-n-slate-11">
        {{ t('CRM.AUTOMATIONS.TEST.HINT') }}
      </p>

      <div class="flex flex-col gap-2">
        <label class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.AUTOMATIONS.TEST.DEAL') }}
        </label>
        <Select v-model="dealId" :options="dealOptions" />
      </div>

      <Button
        :label="t('CRM.AUTOMATIONS.TEST.RUN')"
        icon="i-lucide-play"
        color="blue"
        type="button"
        :is-loading="isRunning"
        @click="run"
      />

      <div v-if="isRunning" class="flex justify-center py-6">
        <Spinner />
      </div>

      <div v-else-if="result" class="flex flex-col gap-3">
        <span class="text-xs font-medium text-n-slate-11">
          {{ t('CRM.AUTOMATIONS.TEST.RESULT') }}
        </span>
        <div class="flex flex-col gap-1">
          <div
            v-for="row in traceRows"
            :key="row.index"
            class="flex items-start gap-2 p-2 border rounded-lg bg-n-alpha-black1 border-n-weak"
          >
            <span
              class="flex items-center justify-center mt-0.5 text-[10px] rounded-full size-5 bg-n-slate-4 text-n-slate-12 shrink-0"
            >
              {{ row.index }}
            </span>
            <div class="flex flex-col min-w-0">
              <span class="text-xs font-medium truncate text-n-slate-12">
                {{ row.label }}
              </span>
              <span class="text-[11px] text-n-slate-11">
                {{ row.outcomeLabel }}
              </span>
            </div>
          </div>
        </div>
        <span class="text-xs text-n-slate-11">
          {{
            t('CRM.AUTOMATIONS.TEST.STATUS', {
              status: t(
                `CRM.AUTOMATIONS.TEST.STATUSES.${result.status.toUpperCase()}`
              ),
            })
          }}
        </span>
      </div>
    </div>
  </div>
</template>
