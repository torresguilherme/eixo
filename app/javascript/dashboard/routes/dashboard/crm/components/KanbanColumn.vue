<script setup>
import { computed, nextTick, ref } from 'vue';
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

const emit = defineEmits(['add', 'quickAdd']);

const { t } = useI18n();

// Quick add: name and value typed in the column itself, Enter saves and keeps
// the form open for the next one; "more details" opens the full form.
const isQuickAdding = ref(false);
const quickName = ref('');
const quickValue = ref('');
const nameInput = ref(null);

const openQuickAdd = async () => {
  isQuickAdding.value = true;
  await nextTick();
  nameInput.value?.focus();
};

const closeQuickAdd = () => {
  isQuickAdding.value = false;
  quickName.value = '';
  quickValue.value = '';
};

const submitQuickAdd = () => {
  const name = quickName.value.trim();
  if (!name) return;
  emit('quickAdd', {
    stage: props.stage,
    name,
    value: quickValue.value,
  });
  quickName.value = '';
  quickValue.value = '';
  nameInput.value?.focus();
};

const openFullForm = () => {
  closeQuickAdd();
  emit('add', props.stage);
};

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
    class="flex flex-col w-72 min-w-[18rem] max-w-[18rem] h-full rounded-lg bg-n-solid-2 border border-n-weak"
  >
    <header
      class="flex items-center gap-2 px-3 pt-2.5 pb-1 border-t-2 rounded-t-xl"
      :style="{ borderTopColor: dealStageColor(stage) }"
    >
      <h3 class="flex-1 mb-0 text-sm font-semibold truncate text-n-slate-12">
        {{ stage.name }}
      </h3>
      <span
        class="px-1.5 text-xs font-medium rounded-md tabular-nums bg-n-alpha-2 text-n-slate-11"
      >
        {{ count }}
      </span>
    </header>
    <div
      class="px-3 pb-2 text-xs border-b tabular-nums text-n-slate-10 border-n-weak"
    >
      {{ totalsText }}
    </div>
    <div class="flex-1 min-h-0 p-2 overflow-y-auto">
      <form
        v-if="isQuickAdding"
        class="flex flex-col gap-2 p-2 mb-2 border rounded-lg bg-n-solid-1 border-n-brand"
        @submit.prevent="submitQuickAdd"
        @keydown.esc="closeQuickAdd"
      >
        <input
          ref="nameInput"
          v-model="quickName"
          type="text"
          :placeholder="t('CRM.PIPELINE.QUICK_ADD.NAME')"
          :aria-label="t('CRM.PIPELINE.QUICK_ADD.NAME')"
          class="h-8 px-2 mb-0 text-sm border-0 rounded-md bg-n-alpha-1 text-n-slate-12"
        />
        <input
          v-model="quickValue"
          type="number"
          min="0"
          step="0.01"
          inputmode="decimal"
          :placeholder="t('CRM.PIPELINE.QUICK_ADD.VALUE')"
          :aria-label="t('CRM.PIPELINE.QUICK_ADD.VALUE')"
          class="h-8 px-2 mb-0 text-sm border-0 rounded-md bg-n-alpha-1 text-n-slate-12"
        />
        <div class="flex items-center gap-1">
          <Button
            type="submit"
            size="xs"
            color="blue"
            :label="t('CRM.PIPELINE.QUICK_ADD.SAVE')"
            :disabled="!quickName.trim()"
          />
          <Button
            type="button"
            size="xs"
            variant="ghost"
            color="slate"
            :label="t('CRM.PIPELINE.QUICK_ADD.CANCEL')"
            @click="closeQuickAdd"
          />
          <Button
            type="button"
            size="xs"
            variant="link"
            color="slate"
            class="ml-auto"
            :label="t('CRM.PIPELINE.QUICK_ADD.MORE')"
            @click="openFullForm"
          />
        </div>
      </form>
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
        @click="openQuickAdd"
      />
    </footer>
  </section>
</template>
