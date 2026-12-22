<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';

// One line of the roadmap on the left of the guide.
const props = defineProps({
  step: { type: Object, required: true },
  status: { type: String, default: 'pending' },
  isSelected: { type: Boolean, default: false },
});

defineEmits(['select']);

const { t } = useI18n();

const isDone = computed(() => props.status === 'done');
const isSkipped = computed(() => props.status === 'skipped');
</script>

<template>
  <button
    type="button"
    class="flex items-center w-full gap-3 px-3 py-2.5 text-left rounded-lg transition-colors"
    :class="
      isSelected ? 'bg-n-alpha-2 ring-1 ring-n-strong' : 'hover:bg-n-alpha-1'
    "
    :aria-current="isSelected ? 'step' : undefined"
    @click="$emit('select')"
  >
    <span
      class="flex items-center justify-center rounded-full size-6 shrink-0"
      :class="{
        'bg-n-teal-9 text-white': isDone,
        'border border-dashed border-n-slate-8 text-n-slate-9': isSkipped,
        'border-2 border-n-slate-7': !isDone && !isSkipped,
      }"
    >
      <Icon v-if="isDone" icon="i-lucide-check" class="size-3.5" />
      <Icon v-else-if="isSkipped" icon="i-lucide-minus" class="size-3" />
    </span>
    <span class="flex-1 min-w-0">
      <span
        class="block text-sm truncate"
        :class="
          isDone || isSkipped
            ? 'text-n-slate-11'
            : 'font-medium text-n-slate-12'
        "
      >
        {{ t(step.titleKey) }}
      </span>
    </span>
    <span
      v-if="step.essential && !isDone"
      class="px-1.5 py-px text-[10px] font-medium rounded bg-n-amber-3 text-n-amber-12 shrink-0"
    >
      {{ t('SETUP_GUIDE.BADGES.ESSENTIAL') }}
    </span>
  </button>
</template>
