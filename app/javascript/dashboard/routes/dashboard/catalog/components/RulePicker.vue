<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import RuleSelect from './RuleSelect.vue';

// Several records chosen one at a time, with a native select: works by keyboard and on a phone.
const props = defineProps({
  options: { type: Array, required: true },
  label: { type: String, required: true },
  placeholder: { type: String, required: true },
  error: { type: String, default: '' },
});

const model = defineModel({ type: Array, default: () => [] });
const { t } = useI18n();

const left = computed(() =>
  props.options.filter(option => !model.value.includes(option.value))
);
const labelOf = id =>
  props.options.find(option => option.value === id)?.label ||
  t('CATALOG.RULES.FORM.MISSING_RECORD');
const add = value => {
  if (value !== '') model.value = [...model.value, Number(value)];
};
</script>

<template>
  <div class="grid gap-2">
    <span class="text-sm font-medium text-n-slate-12">{{ label }}</span>
    <ul v-if="model.length" class="flex flex-wrap gap-2 p-0 m-0 list-none">
      <li v-for="id in model" :key="id" class="max-w-full">
        <button
          type="button"
          class="flex items-center max-w-full gap-1.5 px-2 min-h-8 text-sm border rounded-lg border-n-weak text-n-slate-12 hover:bg-n-alpha-1"
          :aria-label="t('CATALOG.RULES.FORM.REMOVE', { name: labelOf(id) })"
          @click="model = model.filter(value => value !== id)"
        >
          <span class="truncate">{{ labelOf(id) }}</span>
          <span
            class="i-lucide-x size-3.5 shrink-0 text-n-slate-11"
            aria-hidden="true"
          />
        </button>
      </li>
    </ul>
    <RuleSelect
      v-if="left.length"
      model-value=""
      :options="left"
      :placeholder="placeholder"
      :aria-label="placeholder"
      :error="error"
      @update:model-value="add"
    />
  </div>
</template>
