<script setup>
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  dealStageColor,
  formatDealValue,
} from 'dashboard/helper/crm/dealFormatters';

defineProps({
  stage: { type: Object, required: true },
  count: { type: Number, default: 0 },
  totalCount: { type: Number, default: null },
  total: { type: Number, default: 0 },
  currency: { type: String, default: '' },
  hasMore: { type: Boolean, default: false },
  isLoadingMore: { type: Boolean, default: false },
  hasError: { type: Boolean, default: false },
});

const emit = defineEmits(['add', 'load-more']);

const { t } = useI18n();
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
      <span class="text-xs text-n-slate-11">{{ totalCount ?? count }}</span>
    </header>
    <div class="px-3 py-1 text-xs text-n-slate-10">
      {{ formatDealValue(total, currency) }}
    </div>
    <div class="flex-1 min-h-0 p-2 overflow-y-auto">
      <slot />
      <div v-if="hasMore || hasError" class="pt-2">
        <Button
          v-if="hasError"
          variant="ghost"
          color="slate"
          size="xs"
          icon="i-lucide-refresh-cw"
          :label="t('CRM.PIPELINE.RETRY_LOAD')"
          class="justify-center w-full"
          @click="emit('load-more', stage)"
        />
        <Button
          v-else
          variant="ghost"
          color="slate"
          size="xs"
          :is-loading="isLoadingMore"
          :label="t('CRM.PIPELINE.LOAD_MORE')"
          class="justify-center w-full"
          @click="emit('load-more', stage)"
        />
      </div>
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
