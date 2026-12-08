<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

const props = defineProps({
  // i18n namespace for the guide, e.g. "INBOX_MGMT.ADD.TELEGRAM_CHANNEL.GUIDE".
  // The guide reads TITLE, DESCRIPTION and the ITEM_1..ITEM_n steps from it.
  namespace: {
    type: String,
    required: true,
  },
  // Number of steps to render for the guide.
  stepCount: {
    type: Number,
    default: 3,
  },
  // Optional external link shown under the steps, with its own label.
  linkLabel: {
    type: String,
    default: '',
  },
  linkHref: {
    type: String,
    default: '',
  },
});

const { t } = useI18n();

// The guide is intentionally generic over its namespace, so the keys are built
// from the prop rather than written literally.
/* eslint-disable @intlify/vue-i18n/no-dynamic-keys */
const title = computed(() => t(`${props.namespace}.TITLE`));
const description = computed(() => t(`${props.namespace}.DESCRIPTION`));
const steps = computed(() =>
  Array.from({ length: props.stepCount }, (_, index) =>
    t(`${props.namespace}.ITEM_${index + 1}`)
  )
);
/* eslint-enable @intlify/vue-i18n/no-dynamic-keys */
</script>

<template>
  <div
    class="flex flex-col gap-3 p-4 mb-6 border rounded-2xl border-n-weak bg-n-alpha-1"
  >
    <h3 class="text-sm font-medium text-n-slate-12">
      {{ title }}
    </h3>
    <p class="text-sm text-n-slate-11">{{ description }}</p>
    <ol class="flex flex-col gap-2">
      <li
        v-for="(step, index) in steps"
        :key="index"
        class="flex items-start gap-3 text-sm text-n-slate-11"
      >
        <span
          class="grid place-items-center shrink-0 mt-0.5 rounded-full size-5 bg-n-alpha-3 text-xs text-n-slate-12"
        >
          {{ index + 1 }}
        </span>
        <span>{{ step }}</span>
      </li>
    </ol>
    <a
      v-if="linkLabel && linkHref"
      :href="linkHref"
      target="_blank"
      rel="noopener noreferrer nofollow"
      class="self-start text-sm text-n-blue-11 hover:underline"
    >
      {{ linkLabel }}
    </a>
  </div>
</template>
