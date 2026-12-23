<script setup>
import { computed } from 'vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';

// The activation window a flow only fires inside. Disabled by default so enabling it is an
// explicit choice; when enabled, the flow runs only on the selected weekdays between the
// start and end times (account time zone). `days` uses Date#wday (0 = Sunday).
const hours = defineModel({ type: Object, required: true });

// Sunday-first to match how the week reads in the calendar and the backend's wday.
const DAYS = [
  { value: 0, key: 'SUN' },
  { value: 1, key: 'MON' },
  { value: 2, key: 'TUE' },
  { value: 3, key: 'WED' },
  { value: 4, key: 'THU' },
  { value: 5, key: 'FRI' },
  { value: 6, key: 'SAT' },
];

const enabled = computed(() => hours.value.enabled);

const update = changes => {
  hours.value = { ...hours.value, ...changes };
};

// No day picked means every day (the backend default), so the hint reflects that.
const allDays = computed(() => (hours.value.days || []).length === 0);

const toggleDay = day => {
  const current = hours.value.days || [];
  const next = current.includes(day)
    ? current.filter(value => value !== day)
    : [...current, day].sort((a, b) => a - b);
  update({ days: next });
};
</script>

<template>
  <div class="flex flex-col gap-2">
    <div class="flex items-center justify-between gap-3">
      <div class="flex flex-col">
        <span class="text-sm font-medium text-n-slate-12">
          {{ $t('CRM.AUTOMATIONS.ACTIVE_HOURS.TITLE') }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.ACTIVE_HOURS.HINT') }}
        </span>
      </div>
      <Button
        :label="
          enabled
            ? $t('CRM.AUTOMATIONS.ACTIVE_HOURS.ENABLED')
            : $t('CRM.AUTOMATIONS.ACTIVE_HOURS.DISABLED')
        "
        :icon="enabled ? 'i-lucide-toggle-right' : 'i-lucide-toggle-left'"
        :color="enabled ? 'teal' : 'slate'"
        faded
        sm
        class="shrink-0"
        @click="update({ enabled: !enabled })"
      />
    </div>

    <div v-if="enabled" class="flex flex-col gap-3 p-3 rounded-lg bg-n-alpha-1">
      <div class="flex flex-col gap-1">
        <span class="text-xs font-medium text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.ACTIVE_HOURS.DAYS') }}
        </span>
        <div class="flex flex-wrap gap-1">
          <button
            v-for="day in DAYS"
            :key="day.value"
            type="button"
            class="px-2 text-xs rounded-md border-0 outline outline-1 outline-n-weak h-7 min-w-10"
            :class="
              (hours.days || []).includes(day.value)
                ? 'bg-n-brand-solid text-white'
                : 'bg-n-alpha-black2 text-n-slate-11'
            "
            @click="toggleDay(day.value)"
          >
            {{ $t(`CRM.AUTOMATIONS.ACTIVE_HOURS.${day.key}`) }}
          </button>
        </div>
        <span v-if="allDays" class="text-xs text-n-slate-10">
          {{ $t('CRM.AUTOMATIONS.ACTIVE_HOURS.ALL_DAYS') }}
        </span>
      </div>

      <div class="flex items-end gap-2">
        <Input
          :model-value="hours.start"
          type="time"
          :label="$t('CRM.AUTOMATIONS.ACTIVE_HOURS.START')"
          class="w-32"
          @update:model-value="update({ start: $event })"
        />
        <Input
          :model-value="hours.end"
          type="time"
          :label="$t('CRM.AUTOMATIONS.ACTIVE_HOURS.END')"
          class="w-32"
          @update:model-value="update({ end: $event })"
        />
      </div>
    </div>
  </div>
</template>
