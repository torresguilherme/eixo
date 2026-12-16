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
          class="flex flex-col items-center justify-center gap-6"
          :class="{
            'mt-48': !showBackdrop && !isRich,
          }"
        >
          <span
            v-if="icon"
            class="flex items-center justify-center rounded-2xl size-14 text-n-brand bg-gradient-to-b from-n-brand/15 to-n-brand/5 outline outline-1 -outline-offset-1 outline-n-brand/20 shadow-[0_8px_24px_-12px_rgb(var(--brand)/0.5)]"
            aria-hidden="true"
          >
            <span :class="icon" class="size-7" />
          </span>
          <div class="flex flex-col items-center justify-center gap-3">
            <h2
              class="font-semibold tracking-tight text-center text-n-slate-12"
              :class="icon || steps.length ? 'text-2xl' : 'text-3xl'"
            >
              {{ title }}
            </h2>
            <p
              v-if="subtitle"
              class="max-w-xl text-base text-center text-n-slate-11 tracking-[0.3px]"
            >
              {{ subtitle }}
            </p>
          </div>
          <ol
            v-if="steps.length"
            class="grid w-full max-w-3xl gap-3 px-4 m-0 list-none sm:grid-cols-3"
          >
            <li
              v-for="(step, index) in steps"
              :key="index"
              class="flex items-start gap-3 p-4 text-sm text-start rounded-xl bg-n-solid-1 outline outline-1 outline-n-weak text-n-slate-11"
            >
              <span
                class="flex items-center justify-center text-xs font-semibold rounded-full size-6 shrink-0 bg-n-alpha-2 text-n-slate-12"
              >
                {{ index + 1 }}
              </span>
              <span>{{ step }}</span>
            </li>
          </ol>
          <Policy :permissions="actionPerms">
            <slot name="actions" />
          </Policy>
        </div>
      </div>
    </div>
  </section>
</template>
