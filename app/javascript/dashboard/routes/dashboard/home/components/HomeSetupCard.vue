<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Button from 'dashboard/components-next/button/Button.vue';

// Setup progress for administrators. It never blocks anything: it says how far
// the account is, lists the next steps and links straight to each one.
const props = defineProps({
  progress: { type: Object, required: true },
  nextSteps: { type: Array, default: () => [] },
  guideTo: { type: Object, required: true },
});

const emit = defineEmits(['openStep', 'hide']);

const { t } = useI18n();
const router = useRouter();

const percent = computed(() =>
  props.progress.total
    ? Math.round((props.progress.done / props.progress.total) * 100)
    : 0
);
const remaining = computed(() => props.progress.total - props.progress.done);
</script>

<template>
  <section
    class="flex flex-col min-w-0 border rounded-lg border-n-weak bg-n-solid-1"
  >
    <header
      class="flex flex-wrap items-start justify-between px-4 pt-4 gap-x-3 gap-y-2"
    >
      <div class="flex-1 min-w-[12rem]">
        <h2 class="mb-0 text-sm font-semibold text-n-slate-12">
          {{ t('HOME.SETUP.TITLE', { percent }) }}
        </h2>
        <p class="mb-0 text-xs text-n-slate-11">
          {{ t('HOME.SETUP.REMAINING', { count: remaining }, remaining) }}
        </p>
      </div>
      <div class="flex items-center gap-1 shrink-0">
        <Button
          xs
          ghost
          slate
          :label="t('HOME.SETUP.HIDE')"
          @click="emit('hide')"
        />
        <Button
          xs
          faded
          :label="t('HOME.SETUP.CONTINUE')"
          @click="router.push(guideTo)"
        />
      </div>
    </header>
    <div
      class="h-1 mx-4 mt-3 overflow-hidden rounded-full bg-n-alpha-2"
      role="progressbar"
      :aria-valuenow="percent"
      aria-valuemin="0"
      aria-valuemax="100"
      :aria-label="t('HOME.SETUP.EYEBROW')"
    >
      <div
        class="h-full rounded-full bg-n-brand transition-[width] duration-300"
        :style="{ width: `${percent}%` }"
      />
    </div>
    <ul class="flex flex-col py-2 m-0 mt-2 list-none">
      <li v-for="step in nextSteps" :key="step.id">
        <button
          type="button"
          class="flex items-center w-full gap-3 px-4 py-2 text-start transition-colors hover:bg-n-alpha-1 focus-visible:outline focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-n-brand"
          @click="emit('openStep', step)"
        >
          <Icon :icon="step.icon" class="size-4 shrink-0 text-n-slate-11" />
          <span class="flex-1 min-w-0">
            <span class="flex flex-wrap items-center gap-x-2">
              <span class="text-sm text-n-slate-12">
                {{ t(step.titleKey) }}
              </span>
              <span
                v-if="step.essential"
                class="px-1.5 text-[11px] leading-[18px] font-medium rounded-md bg-n-amber-3 text-n-amber-12"
              >
                {{ t('SETUP_GUIDE.BADGES.ESSENTIAL') }}
              </span>
            </span>
            <span class="block text-xs truncate text-n-slate-11">
              {{ t(step.descriptionKey) }}
            </span>
          </span>
          <Icon
            icon="i-lucide-chevron-right"
            class="size-4 shrink-0 text-n-slate-9"
          />
        </button>
      </li>
    </ul>
  </section>
</template>
