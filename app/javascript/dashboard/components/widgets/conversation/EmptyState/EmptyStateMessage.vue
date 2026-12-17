<script>
import EmptyStateCopilot from './EmptyStateCopilot.vue';
import FeaturePlaceholder from './FeaturePlaceholder.vue';

export default {
  components: { EmptyStateCopilot, FeaturePlaceholder },
  props: {
    message: {
      type: String,
      required: true,
    },
    showAskBar: {
      type: Boolean,
      default: false,
    },
  },
};
</script>

<template>
  <div class="flex flex-col items-center justify-center w-full h-full">
    <EmptyStateCopilot v-if="showAskBar" :message="message" />
    <template v-else>
      <span
        class="mb-3 i-lucide-messages-square size-8 text-n-slate-9"
        aria-hidden="true"
      />
      <span class="text-sm font-medium text-center text-n-slate-11">
        {{ message }}
      </span>
    </template>
    <!-- Cmd bar, keyboard shortcuts placeholder -->
    <FeaturePlaceholder :compact="showAskBar" />
  </div>
</template>
