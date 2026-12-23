<script setup>
import { computed } from 'vue';
import { calendarWeekLabels } from '../helpers/DatePickerHelper';

// The labels read the reactive dashboard language, so they follow a change.
const calendarWeeks = computed(() => calendarWeekLabels());
</script>

<template>
  <div class="max-w-md mx-auto grid grid-cols-7 gap-2">
    <div
      v-for="day in calendarWeeks"
      :key="day.id"
      class="flex items-center justify-center font-medium text-sm w-9 h-7 py-1.5 px-2"
    >
      {{ day.label }}
    </div>
  </div>
</template>
