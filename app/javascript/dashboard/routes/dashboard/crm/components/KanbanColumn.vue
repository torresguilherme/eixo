<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  dealStageColor,
  formatDealValue,
} from 'dashboard/helper/crm/dealFormatters';

const props = defineProps({
  stage: { type: Object, required: true },
  count: { type: Number, default: 0 },
  totals: { type: Array, default: () => [] },
});

const emit = defineEmits(['add']);

const { t } = useI18n();

// One formatted figure per currency, so amounts in different currencies are
// shown side by side instead of added together.
const totalsText = computed(() =>
  props.totals
    .map(item => formatDealValue(item.amount, item.currency))
    .join(' · ')
);
</script>

<template>
  <section
    class="flex flex-col w-72 min-w-[18rem] max-w-[18rem] h-full rounded-xl bg-n-solid-2 border border-n-weak"
  >
    <header class="flex items-center gap-2 px-3 py-2 border-b border-n-weak">
      <span
        class="rounded-full size-2 shrink-0"
        :style="{ background: dealStageColor(stage) }"
      />
      <h3 class="flex-1 mb-0 text-sm font-medium truncate text-n-slate-12">
        {{ stage.name }}
      </h3>
      <span class="text-xs text-n-slate-11">{{ count }}</span>
    </header>
    <div class="px-3 py-1 text-xs text-n-slate-10">
      {{ totalsText }}
    </div>
    <div class="flex-1 min-h-0 p-2 overflow-y-auto">
      <slot />
    </div>
    <footer class="p-2 border-t border-n-weak">
      <Button
        variant="ghost"
        color="slate"
        size="xs"
        icon="i-lucide-plus"
        :label="t('CRM.PIPELINE.ADD_DEAL')"
        class="justify-start w-full"
        @click="emit('add', stage)"
      />
    </footer>
  </section>
</template>
