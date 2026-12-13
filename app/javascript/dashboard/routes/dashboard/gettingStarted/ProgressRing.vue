<script setup>
import { computed } from 'vue';

const props = defineProps({
  percent: { type: Number, default: 0 },
  size: { type: Number, default: 64 },
  stroke: { type: Number, default: 8 },
  // For dark backgrounds: white track and text.
  light: { type: Boolean, default: false },
});

const radius = computed(() => (props.size - props.stroke) / 2);
const circumference = computed(() => 2 * Math.PI * radius.value);
const offset = computed(
  () =>
    circumference.value * (1 - Math.min(Math.max(props.percent, 0), 100) / 100)
);
</script>

<template>
  <div
    class="relative shrink-0"
    :style="{ width: `${size}px`, height: `${size}px` }"
    role="img"
    :aria-label="`${percent}%`"
  >
    <svg :width="size" :height="size" class="-rotate-90">
      <circle
        :cx="size / 2"
        :cy="size / 2"
        :r="radius"
        fill="none"
        :stroke-width="stroke"
        :class="light ? 'stroke-white/15' : 'stroke-n-alpha-2'"
      />
      <circle
        :cx="size / 2"
        :cy="size / 2"
        :r="radius"
        fill="none"
        :stroke-width="stroke"
        stroke-linecap="round"
        :stroke-dasharray="circumference"
        :stroke-dashoffset="offset"
        class="transition-[stroke-dashoffset] duration-700 ease-out"
        :class="light ? 'stroke-[#F5B841]' : 'stroke-n-brand'"
      />
    </svg>
    <span
      class="absolute inset-0 flex items-center justify-center text-base font-semibold"
      :class="light ? 'text-white' : 'text-n-slate-12'"
    >
      {{ percent }}%
    </span>
  </div>
</template>
