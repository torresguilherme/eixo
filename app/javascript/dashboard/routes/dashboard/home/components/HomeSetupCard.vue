<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import ProgressRing from 'dashboard/routes/dashboard/gettingStarted/ProgressRing.vue';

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
    class="relative overflow-hidden text-white rounded-2xl bg-[#172A3B] p-6"
  >
    <div
      class="absolute rounded-full pointer-events-none -top-24 -right-16 size-72 bg-[#2E6BD8] opacity-25 blur-3xl"
    />
    <div class="relative flex flex-col gap-6 lg:flex-row lg:items-center">
      <div class="flex items-center gap-5 lg:w-80 shrink-0">
        <ProgressRing :percent="percent" :size="84" light />
        <div class="min-w-0">
          <p class="text-xs font-medium tracking-wide uppercase text-white/60">
            {{ t('HOME.SETUP.EYEBROW') }}
          </p>
          <h2 class="text-lg font-semibold leading-snug">
            {{ t('HOME.SETUP.TITLE', { percent }) }}
          </h2>
          <p class="text-sm text-white/70">
            {{ t('HOME.SETUP.REMAINING', { count: remaining }, remaining) }}
          </p>
        </div>
      </div>

      <ul class="flex flex-col flex-1 min-w-0 gap-2 list-none">
        <li v-for="step in nextSteps" :key="step.id">
          <button
            type="button"
            class="flex items-center w-full gap-3 px-3 py-2.5 text-left transition-colors rounded-xl bg-white/5 hover:bg-white/10 ring-1 ring-white/10"
            @click="emit('openStep', step)"
          >
            <span
              class="flex items-center justify-center shrink-0 size-8 rounded-lg bg-white/10"
            >
              <Icon :icon="step.icon" class="size-4" />
            </span>
            <span class="flex-1 min-w-0">
              <span class="flex flex-wrap items-center gap-x-2 gap-y-0.5">
                <span class="text-sm font-medium">
                  {{ t(step.titleKey) }}
                </span>
                <span
                  v-if="step.essential"
                  class="px-1.5 py-px text-[10px] font-medium rounded bg-[#F5B841]/20 text-[#F5B841]"
                >
                  {{ t('SETUP_GUIDE.BADGES.ESSENTIAL') }}
                </span>
              </span>
              <span class="block text-xs truncate text-white/60">
                {{ t(step.descriptionKey) }}
              </span>
            </span>
          </button>
        </li>
      </ul>

      <div class="flex gap-2 lg:flex-col shrink-0">
        <Button
          :label="t('HOME.SETUP.CONTINUE')"
          icon="i-lucide-arrow-right"
          trailing-icon
          class="!bg-white !text-[#172A3B]"
          @click="router.push(guideTo)"
        />
        <Button
          :label="t('HOME.SETUP.HIDE')"
          variant="ghost"
          color="slate"
          class="!text-white/70 hover:!text-white"
          @click="emit('hide')"
        />
      </div>
    </div>
  </section>
</template>
