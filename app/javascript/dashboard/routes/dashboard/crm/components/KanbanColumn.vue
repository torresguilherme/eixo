<script setup>
import { DEFAULT_DEAL_CURRENCY } from 'dashboard/helper/crm/constants';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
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
  <!-- Columns share the board's width (no sideways scroll on a laptop with
       five stages); an empty one takes less room so the full ones read. -->
  <section
    class="flex flex-col h-full rounded-lg bg-n-alpha-1"
    :class="
      count || isQuickAdding
        ? 'flex-1 basis-0 min-w-[14rem] max-w-[22rem]'
        : 'flex-none w-[11rem]'
    "
  >
    <header class="flex items-center gap-2 ps-3 pe-1.5 pt-2">
      <span
        class="rounded-full size-2 shrink-0"
        :style="{ background: dealStageColor(stage) }"
        aria-hidden="true"
      />
      <h3 class="flex-1 mb-0 text-sm font-semibold truncate text-n-slate-12">
        {{ stage.name }}
      </h3>
      <span class="text-xs font-medium tabular-nums text-n-slate-11">
        {{ count }}
      </span>
      <Button
        variant="ghost"
        color="slate"
        size="xs"
        icon="i-lucide-plus"
        data-test="column-add"
        :aria-label="t('CRM.PIPELINE.ADD_DEAL')"
        :title="t('CRM.PIPELINE.ADD_DEAL')"
        @click="openQuickAdd"
      />
    </header>
    <div class="px-3 pb-2 text-xs tabular-nums text-n-slate-10">
      {{ totalsText }}
    </div>
    <div class="flex-1 min-h-0 px-2 pb-2 overflow-y-auto">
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
          class="h-8 px-3 !mb-0 text-sm rounded-lg reset-base bg-n-alpha-black2 text-n-slate-12"
        />
        <MoneyInput
          v-model="quickValue"
          size="sm"
          :currency="DEFAULT_DEAL_CURRENCY"
          :placeholder="t('CRM.PIPELINE.QUICK_ADD.VALUE')"
          :aria-label="t('CRM.PIPELINE.QUICK_ADD.VALUE')"
        />
        <div class="flex flex-wrap items-center gap-1">
          <Button
            type="submit"
            size="xs"
            class="shrink-0"
            color="blue"
            :label="t('CRM.PIPELINE.QUICK_ADD.SAVE')"
            :disabled="!quickName.trim()"
          />
          <Button
            type="button"
            size="xs"
            class="shrink-0"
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
            class="ms-auto shrink-0"
            :label="t('CRM.PIPELINE.QUICK_ADD.MORE')"
            @click="openFullForm"
          />
        </div>
      </form>
      <slot />
    </div>
  </section>
</template>
