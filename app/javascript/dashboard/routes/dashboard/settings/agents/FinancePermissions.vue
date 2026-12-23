<script setup>
import { useI18n } from 'vue-i18n';
import { FINANCE_PERMISSIONS } from 'dashboard/constants/permissions';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';

const model = defineModel({ type: Array, default: () => [] });
const { t } = useI18n();

const OPTIONS = Object.entries(FINANCE_PERMISSIONS).map(([key, value]) => ({
  key,
  value,
}));

// Nobody can work in a module they cannot open: any other permission brings
// the viewing one, and taking the viewing one away takes them all.
const toggle = (value, enabled) => {
  if (value === FINANCE_PERMISSIONS.VIEW && !enabled) {
    model.value = [];
    return;
  }
  const next = new Set(model.value);
  if (enabled) next.add(value).add(FINANCE_PERMISSIONS.VIEW);
  else next.delete(value);
  model.value = OPTIONS.map(option => option.value).filter(item =>
    next.has(item)
  );
};
</script>

<template>
  <fieldset class="p-0 m-0 mb-4 border-0">
    <legend class="mb-1 text-sm font-medium text-n-slate-12">
      {{ t('AGENT_MGMT.FINANCE.TITLE') }}
    </legend>
    <p class="mb-2 text-sm text-n-slate-11">
      {{ t('AGENT_MGMT.FINANCE.DESCRIPTION') }}
    </p>
    <div
      class="flex flex-col border divide-y rounded-lg border-n-weak divide-n-weak"
    >
      <label
        v-for="{ key, value } in OPTIONS"
        :key="value"
        class="flex items-start gap-3 px-3 py-2.5 !mb-0 cursor-pointer"
      >
        <Checkbox
          class="mt-0.5 shrink-0"
          :model-value="model.includes(value)"
          @update:model-value="toggle(value, $event)"
        />
        <span class="flex flex-col min-w-0">
          <span class="text-sm font-medium text-n-slate-12">
            {{ t(`AGENT_MGMT.FINANCE.OPTIONS.${key}.LABEL`) }}
          </span>
          <span class="text-xs font-normal text-n-slate-11">
            {{ t(`AGENT_MGMT.FINANCE.OPTIONS.${key}.HINT`) }}
          </span>
        </span>
      </label>
    </div>
  </fieldset>
</template>
