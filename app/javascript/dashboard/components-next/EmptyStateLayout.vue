<script setup>
import { computed } from 'vue';
import Policy from 'dashboard/components/policy.vue';

const props = defineProps({
  title: {
    type: String,
    required: true,
  },
  subtitle: {
    type: String,
    required: true,
  },
  actionPerms: {
    type: Array,
    default: () => [],
  },
  showBackdrop: {
    type: Boolean,
    default: true,
  },
  // Optional: an icon class (e.g. i-lucide-qr-code) shown above the title.
  icon: {
    type: String,
    default: '',
  },
  // Optional: up to three short sentences explaining how the feature works.
  steps: {
    type: Array,
    default: () => [],
  },
});

// With an icon or steps the block is taller: center it and let it scroll.
const isRich = computed(() => Boolean(props.icon || props.steps.length));
</script>

<template>
  <section
    class="relative flex flex-col items-center justify-center w-full h-full overflow-hidden"
  >
    <div
      class="relative w-full max-w-5xl mx-auto h-full"
      :class="isRich ? 'overflow-y-auto' : 'overflow-hidden max-h-[28rem]'"
    >
      <div
        v-if="showBackdrop"
        class="w-full h-full space-y-4 overflow-y-hidden opacity-50 pointer-events-none"
      >
        <slot name="empty-state-item" />
      </div>
      <div
        class="flex flex-col items-center w-full"
        :class="{
          'h-full justify-end pb-20': !isRich,
          'min-h-full justify-center py-10': isRich,
          'absolute inset-x-0 bottom-0 bg-gradient-to-t from-n-surface-1 from-25% to-transparent':
            showBackdrop,
        }"
      >
        <div
          class="flex flex-col items-center justify-center gap-4"
          :class="{
            'mt-48': !showBackdrop && !isRich,
          }"
        >
          <span
            v-if="icon"
            :class="icon"
            class="size-6 text-n-slate-10"
            aria-hidden="true"
          />
          <div class="flex flex-col items-center justify-center gap-1.5">
            <h2
              class="mb-0 font-semibold text-center text-n-slate-12"
              :class="isRich ? 'text-base' : 'text-xl'"
            >
              {{ title }}
            </h2>
            <p
              v-if="subtitle"
              class="max-w-md mb-0 text-sm text-center text-n-slate-11"
            >
              {{ subtitle }}
            </p>
          </div>
          <ul
            v-if="steps.length"
            class="flex flex-col w-full max-w-md gap-1.5 px-4 m-0 text-sm list-none text-start text-n-slate-11"
          >
            <li
              v-for="(step, index) in steps"
              :key="index"
              class="flex items-start gap-2"
            >
              <span
                class="mt-2 rounded-full size-1 shrink-0 bg-n-slate-8"
                aria-hidden="true"
              />
              <span>{{ step }}</span>
            </li>
          </ul>
          <Policy :permissions="actionPerms">
            <slot name="actions" />
          </Policy>
        </div>
      </div>
    </div>
  </section>
</template>
