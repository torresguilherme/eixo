<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  currentStep: { type: Number, default: 1 },
});

const { t } = useI18n();
const globalConfig = useMapGetter('globalConfig/get');

const brandLogo = computed(
  () => globalConfig.value.logoDark || globalConfig.value.logo
);

const STEPS = [
  { number: 1, key: 'COMPANY' },
  { number: 2, key: 'GUIDE' },
  { number: 3, key: 'SELL' },
];

const BENEFITS = [
  { icon: 'i-lucide-messages-square', key: 'CONVERSATIONS' },
  { icon: 'i-lucide-kanban', key: 'PIPELINE' },
  { icon: 'i-lucide-receipt-text', key: 'FINANCE' },
  { icon: 'i-lucide-sparkles', key: 'AI' },
];

const stepState = number => {
  if (number < props.currentStep) return 'done';
  if (number === props.currentStep) return 'current';
  return 'next';
};
</script>

<template>
  <aside
    class="sticky top-0 hidden lg:flex h-screen w-[28rem] xl:w-[32rem] shrink-0 flex-col justify-between gap-8 p-10 xl:p-12 overflow-y-auto overflow-x-hidden bg-[#172A3B]"
  >
    <div
      aria-hidden="true"
      class="pointer-events-none absolute -top-24 -end-24 rounded-full size-96 bg-[#F2A65A]/10 blur-3xl"
    />
    <div
      aria-hidden="true"
      class="pointer-events-none absolute -start-32 -bottom-32 rounded-full size-[30rem] bg-[#F2A65A]/5 blur-3xl"
    />

    <img
      v-if="brandLogo"
      :src="brandLogo"
      :alt="globalConfig.installationName"
      class="relative w-auto h-12"
    />

    <div class="relative">
      <h2 class="text-3xl font-semibold leading-tight text-white">
        {{ t('ONBOARDING_NEXT.BRAND.TITLE') }}
      </h2>
      <p class="mt-3 text-base text-[#E9E5DC]/80">
        {{ t('ONBOARDING_NEXT.BRAND.SUBTITLE') }}
      </p>

      <ol class="mt-6 space-y-3">
        <li
          v-for="step in STEPS"
          :key="step.key"
          class="flex items-start gap-3"
        >
          <span
            class="grid size-7 shrink-0 place-items-center rounded-full text-sm font-semibold"
            :class="{
              'bg-[#F2A65A] text-[#172A3B]': stepState(step.number) !== 'next',
              'border border-[#E9E5DC]/30 text-[#E9E5DC]/60':
                stepState(step.number) === 'next',
            }"
          >
            <Icon
              v-if="stepState(step.number) === 'done'"
              icon="i-lucide-check"
              class="size-4"
            />
            <template v-else>{{ step.number }}</template>
          </span>
          <div>
            <p
              class="text-sm font-semibold"
              :class="
                stepState(step.number) === 'next'
                  ? 'text-[#E9E5DC]/60'
                  : 'text-white'
              "
            >
              {{ t(`ONBOARDING_NEXT.BRAND.STEPS.${step.key}.TITLE`) }}
            </p>
            <p class="text-sm text-[#E9E5DC]/60">
              {{ t(`ONBOARDING_NEXT.BRAND.STEPS.${step.key}.DESCRIPTION`) }}
            </p>
          </div>
        </li>
      </ol>

      <div class="h-px my-6 bg-[#E9E5DC]/10" />

      <p
        class="mb-4 text-xs font-semibold tracking-wider uppercase text-[#F2A65A]"
      >
        {{ t('ONBOARDING_NEXT.BRAND.BENEFITS_TITLE') }}
      </p>
      <ul class="space-y-3">
        <li
          v-for="benefit in BENEFITS"
          :key="benefit.key"
          class="flex items-start gap-3"
        >
          <span
            class="grid rounded-lg size-9 shrink-0 place-items-center bg-[#F2A65A]/15 text-[#F2A65A]"
          >
            <Icon :icon="benefit.icon" class="size-5" />
          </span>
          <span class="text-sm leading-snug text-[#E9E5DC]/90">
            {{ t(`ONBOARDING_NEXT.BRAND.BENEFITS.${benefit.key}`) }}
          </span>
        </li>
      </ul>
    </div>

    <p class="relative text-sm text-[#E9E5DC]/50">
      {{ t('ONBOARDING_NEXT.BRAND.FOOTER') }}
    </p>
  </aside>
</template>
