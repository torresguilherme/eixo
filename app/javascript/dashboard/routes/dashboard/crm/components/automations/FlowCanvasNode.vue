<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import { fallsThrough } from 'dashboard/helper/crm/flowGraph';

// One block on the Salesbot canvas: a compact summary of a step. The step is edited in the
// side panel, so the card stays small enough to arrange freely. The canvas owns dragging,
// selection and connecting; the card only reports where a gesture started and its height.
const props = defineProps({
  step: { type: Object, required: true },
  index: { type: Number, required: true },
  actionTypes: { type: Array, default: () => [] },
  selected: { type: Boolean, default: false },
  // Highlighted while a connection is dragged over this block.
  dropTarget: { type: Boolean, default: false },
  // 'error', 'warning' or '' — the worst pre-save problem on this step.
  issueLevel: { type: String, default: '' },
});

const emit = defineEmits([
  'bodyPointerdown',
  'connectStart',
  'resize',
  'keyMove',
  'select',
]);

const { t } = useI18n();
const cardRef = ref(null);
let observer = null;

onMounted(() => {
  if (!cardRef.value || typeof ResizeObserver === 'undefined') return;
  observer = new ResizeObserver(entries => {
    const entry = entries[0];
    if (entry)
      emit(
        'resize',
        Math.round(
          entry.borderBoxSize?.[0]?.blockSize || entry.contentRect.height
        )
      );
  });
  observer.observe(cardRef.value);
});
onBeforeUnmount(() => observer?.disconnect());

const KIND_META = {
  message: {
    icon: 'i-lucide-message-square',
    label: 'CRM.AUTOMATIONS.STEPS.MESSAGE_LABEL',
  },
  ask: {
    icon: 'i-lucide-message-circle-question',
    label: 'CRM.AUTOMATIONS.STEPS.ASK_LABEL',
  },
  survey: {
    icon: 'i-lucide-star',
    label: 'CRM.AUTOMATIONS.STEPS.SURVEY_LABEL',
  },
  action: { icon: 'i-lucide-zap', label: 'CRM.AUTOMATIONS.STEPS.ACTION_LABEL' },
  wait: { icon: 'i-lucide-timer', label: 'CRM.AUTOMATIONS.STEPS.WAIT_LABEL' },
  if: { icon: 'i-lucide-git-branch', label: 'CRM.AUTOMATIONS.IF.LABEL' },
  goto: {
    icon: 'i-lucide-corner-down-right',
    label: 'CRM.AUTOMATIONS.STEPS.GOTO_LABEL',
  },
  end: {
    icon: 'i-lucide-circle-stop',
    label: 'CRM.AUTOMATIONS.STEPS.END_LABEL',
  },
};

const meta = computed(() => KIND_META[props.step.kind] || KIND_META.action);
const kindLabel = computed(() => t(meta.value.label));

const truncate = (value, size = 90) => {
  const text = String(value || '').trim();
  return text.length > size ? `${text.slice(0, size - 1)}…` : text;
};

const waitText = minutes => {
  const value = Number(minutes) || 0;
  if (value && value % 1440 === 0)
    return t(
      'CRM.AUTOMATIONS.CANVAS.SUMMARY.DAYS',
      { count: value / 1440 },
      value / 1440
    );
  if (value && value % 60 === 0)
    return t(
      'CRM.AUTOMATIONS.CANVAS.SUMMARY.HOURS',
      { count: value / 60 },
      value / 60
    );
  return t('CRM.AUTOMATIONS.CANVAS.SUMMARY.MINUTES', { count: value }, value);
};

const actionName = name =>
  props.actionTypes.find(action => action.key === name)?.label || '';

// One line that says what the step does, or what is missing.
const summary = computed(() => {
  const { kind, payload = {} } = props.step;
  if (kind === 'message' || kind === 'ask') return truncate(payload.content);
  if (kind === 'wait') return waitText(payload.minutes);
  if (kind === 'action') return actionName(payload.action_name);
  if (kind === 'goto') {
    return payload.label
      ? t('CRM.AUTOMATIONS.CANVAS.SUMMARY.GOTO', { name: payload.label })
      : '';
  }
  if (kind === 'end') return t('CRM.AUTOMATIONS.STEPS.END_HINT');
  if (kind === 'survey') return t('CRM.AUTOMATIONS.CANVAS.SUMMARY.SURVEY');
  if (kind === 'if') {
    const count = (payload.conditions || []).length;
    return t('CRM.AUTOMATIONS.CANVAS.SUMMARY.CONDITIONS', { count }, count);
  }
  return '';
});

// The two inner branches of an if, which run before the flow continues below it.
const branches = computed(() => {
  if (props.step.kind !== 'if') return [];
  return [
    {
      key: 'then',
      label: t('CRM.AUTOMATIONS.IF.THEN'),
      count: (props.step.payload?.then || []).length,
    },
    {
      key: 'else',
      label: t('CRM.AUTOMATIONS.IF.ELSE'),
      count: (props.step.payload?.else || []).length,
    },
  ];
});

const hasOutput = computed(() => fallsThrough(props.step));

const ariaLabel = computed(() =>
  t('CRM.AUTOMATIONS.CANVAS.NODE_ARIA', {
    index: props.index + 1,
    kind: kindLabel.value,
    summary: summary.value || t('CRM.AUTOMATIONS.CANVAS.SUMMARY.INCOMPLETE'),
  })
);

// Arrow keys move a focused block, the keyboard equivalent of dragging it.
const onKeydown = event => {
  const step = event.shiftKey ? 40 : 10;
  const moves = {
    ArrowUp: [0, -step],
    ArrowDown: [0, step],
    ArrowLeft: [-step, 0],
    ArrowRight: [step, 0],
  };
  if (moves[event.key]) {
    event.preventDefault();
    emit('keyMove', moves[event.key]);
  } else if (event.key === 'Enter' || event.key === ' ') {
    event.preventDefault();
    emit('select');
  }
};
</script>

<template>
  <div
    ref="cardRef"
    role="button"
    tabindex="0"
    :aria-label="ariaLabel"
    :aria-pressed="selected"
    data-flow-node
    class="absolute w-64 select-none rounded-lg border bg-n-surface-2 cursor-grab touch-none transition-shadow duration-150 focus:outline-none focus-visible:ring-2 focus-visible:ring-n-brand"
    :class="[
      selected ? 'border-n-brand ring-1 ring-n-brand' : 'border-n-weak',
      dropTarget ? 'ring-2 ring-n-brand' : '',
    ]"
    :style="{ left: `${step.positionX}px`, top: `${step.positionY}px` }"
    @pointerdown="emit('bodyPointerdown', $event)"
    @keydown="onKeydown"
  >
    <div class="flex items-center gap-2 px-3 pt-2.5">
      <Icon :icon="meta.icon" class="size-4 shrink-0 text-n-slate-11" />
      <span class="text-xs font-medium truncate text-n-slate-11 grow">
        {{ kindLabel }}
      </span>
      <Icon
        v-if="issueLevel"
        icon="i-lucide-triangle-alert"
        class="size-4 shrink-0"
        :class="issueLevel === 'error' ? 'text-n-ruby-11' : 'text-n-amber-11'"
      />
      <span class="text-xs tabular-nums text-n-slate-10">{{ index + 1 }}</span>
    </div>
    <p
      class="px-3 pt-1 mb-0 text-sm break-words line-clamp-2"
      :class="summary ? 'text-n-slate-12' : 'text-n-slate-10 italic'"
    >
      {{ summary || t('CRM.AUTOMATIONS.CANVAS.SUMMARY.INCOMPLETE') }}
    </p>
    <p
      v-if="step.label"
      class="px-3 pt-1 mb-0 text-xs truncate text-n-slate-11"
    >
      {{ t('CRM.AUTOMATIONS.CANVAS.SUMMARY.NAMED', { name: step.label }) }}
    </p>
    <ul v-if="branches.length" class="px-3 pt-2 mb-0 space-y-1">
      <li
        v-for="branch in branches"
        :key="branch.key"
        class="flex items-center justify-between gap-2 px-2 py-1 text-xs rounded bg-n-alpha-1 text-n-slate-11"
      >
        <span>{{ branch.label }}</span>
        <span class="tabular-nums">
          {{
            t(
              'CRM.AUTOMATIONS.CANVAS.SUMMARY.BRANCH_STEPS',
              { count: branch.count },
              branch.count
            )
          }}
        </span>
      </li>
    </ul>
    <div class="h-3" />
    <button
      v-if="hasOutput"
      type="button"
      data-flow-handle
      class="absolute flex items-center justify-center p-0 -translate-x-1/2 border border-solid rounded-full left-1/2 -bottom-3 size-6 after:absolute after:-inset-2 after:content-[''] bg-n-surface-2 border-n-slate-8 text-n-slate-11 shadow-sm cursor-crosshair hover:border-n-brand hover:text-n-brand"
      :aria-label="t('CRM.AUTOMATIONS.CANVAS.CONNECT')"
      :title="t('CRM.AUTOMATIONS.CANVAS.CONNECT')"
      @pointerdown.stop="emit('connectStart', $event)"
    >
      <Icon icon="i-lucide-arrow-down" class="size-3.5" />
    </button>
  </div>
</template>
