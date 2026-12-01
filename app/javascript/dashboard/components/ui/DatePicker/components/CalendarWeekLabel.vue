<script setup>
import { computed } from 'vue';
import { useLocale } from 'shared/composables/useLocale';
import { getWeekDayLabels } from '../helpers/DatePickerHelper';

const { resolvedLocale } = useLocale();

const weekDayLabels = computed(() => getWeekDayLabels(resolvedLocale.value));
</script>

<template>
  <div class="max-w-md mx-auto grid grid-cols-7 gap-2">
    <div
      v-for="(label, index) in weekDayLabels"
      :key="index"
      class="flex items-center justify-center font-medium text-sm w-9 h-7 py-1.5 px-2"
    >
      {{ label }}
    </div>
  </div>
</template>
