<script setup>
import { computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import SetupGuideStep from './SetupGuideStep.vue';
import { useSetupGuideProgress } from './useSetupGuideProgress';

const { t } = useI18n();
const router = useRouter();
const { accountId, currentAccount } = useAccount();

const {
  sections,
  isRefreshing,
  statusFor,
  isDetected,
  progress,
  refreshDetection,
  toggleStep,
  markConfigured,
} = useSetupGuideProgress(currentAccount);

onMounted(refreshDetection);

const progressPercent = computed(() =>
  progress.value.total
    ? Math.round((progress.value.done / progress.value.total) * 100)
    : 0
);

// A finished step just opens the screen where the admin works. A pending step
// lands on its create flow instead, so "Configurar" doesn't drop the admin on an
// empty list with one more click to reach the form.
const openStep = step => {
  const isDone = statusFor(step.id) === 'done';
  const shouldCreate = !isDone && (step.openRouteName || step.openQuery);

  router.push({
    name:
      shouldCreate && step.openRouteName ? step.openRouteName : step.routeName,
    params: { accountId: accountId.value },
    query: shouldCreate && step.openQuery ? step.openQuery : {},
  });
};

const goToDashboard = () =>
  router.push({ name: 'home', params: { accountId: accountId.value } });
</script>

<template>
  <section
    class="flex flex-col w-full h-full min-h-0 overflow-hidden bg-n-surface-1"
  >
    <header
      class="flex flex-wrap items-center justify-between gap-3 px-6 py-4 border-b border-n-weak"
    >
      <div class="min-w-0">
        <h1 class="text-lg font-medium text-n-slate-12">
          {{ t('SETUP_GUIDE.TITLE') }}
        </h1>
        <p class="text-sm text-n-slate-11">{{ t('SETUP_GUIDE.SUBTITLE') }}</p>
      </div>
      <div class="flex items-center gap-2">
        <span class="text-sm text-n-slate-11">
          {{
            t('SETUP_GUIDE.PROGRESS', {
              done: progress.done,
              total: progress.total,
            })
          }}
        </span>
        <NextButton
          type="button"
          slate
          outline
          sm
          :is-loading="isRefreshing"
          @click="refreshDetection"
        >
          {{ t('SETUP_GUIDE.REFRESH') }}
        </NextButton>
        <NextButton type="button" blue sm @click="goToDashboard">
          {{ t('SETUP_GUIDE.GO_TO_DASHBOARD') }}
        </NextButton>
      </div>
    </header>

    <div class="flex-1 min-h-0 overflow-auto">
      <div class="w-full max-w-3xl px-6 py-6 mx-auto space-y-8">
        <div class="w-full h-1.5 overflow-hidden rounded-full bg-n-weak">
          <div
            class="h-full transition-all bg-n-blue-9"
            :style="{ width: `${progressPercent}%` }"
          />
        </div>

        <section v-for="section in sections" :key="section.id">
          <header class="flex items-center gap-2 mb-1">
            <Icon :icon="section.icon" class="size-4 text-n-slate-11" />
            <h2 class="text-base font-medium text-n-slate-12">
              {{ t(section.titleKey) }}
            </h2>
          </header>
          <p class="mb-3 text-sm text-n-slate-11">
            {{ t(section.descriptionKey) }}
          </p>
          <div
            class="overflow-hidden border rounded-xl border-n-weak bg-n-surface-1"
          >
            <SetupGuideStep
              v-for="step in section.steps"
              :key="step.id"
              :step="step"
              :status="statusFor(step.id)"
              :is-detected="isDetected(step.id)"
              @open="openStep(step)"
              @toggle="toggleStep(step.id)"
              @mark-done="markConfigured(step.id)"
            />
          </div>
        </section>
      </div>
    </div>
  </section>
</template>
