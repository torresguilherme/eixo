<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import SetupGuideStep from './SetupGuideStep.vue';
import SetupGuideDetail from './SetupGuideDetail.vue';
import ProgressRing from './ProgressRing.vue';
import { useSetupGuideProgress } from './useSetupGuideProgress';
import { useOpenSetupStep } from './setupReminder';

const { t } = useI18n();
const router = useRouter();
const { accountId, currentAccount } = useAccount();

const {
  sections,
  isRefreshing,
  statusFor,
  isDetected,
  progress,
  pendingSteps,
  refreshDetection,
  toggleStep,
  markConfigured,
} = useSetupGuideProgress(currentAccount);

const openStep = useOpenSetupStep(accountId, statusFor);

const orderedSteps = computed(() =>
  sections.value.flatMap(section =>
    section.steps.map(step => ({ step, section }))
  )
);

// The step shown on the right. Starts on the first thing still to do, essential
// steps first, so the admin always lands on "what's next" instead of a list.
const selectedId = ref(null);
const selected = computed(
  () =>
    orderedSteps.value.find(item => item.step.id === selectedId.value) ||
    orderedSteps.value.find(
      item => item.step.id === pendingSteps.value[0]?.id
    ) ||
    orderedSteps.value[0]
);
const selectedPosition = computed(
  () =>
    orderedSteps.value.findIndex(
      item => item.step.id === selected.value.step.id
    ) + 1
);

const selectNext = () => {
  const from = selectedPosition.value;
  const rest = orderedSteps.value.slice(from);
  const next =
    rest.find(item => statusFor(item.step.id) === 'pending') || rest[0];
  if (next) selectedId.value = next.step.id;
};

// Pins the step on screen before changing its status: otherwise the default
// selection (first pending step) would move on its own and "next" would skip
// the step that followed.
const pinSelected = () => {
  selectedId.value = selected.value.step.id;
};

const markDoneAndAdvance = async () => {
  pinSelected();
  const wasDone = statusFor(selected.value.step.id) === 'done';
  await markConfigured(selected.value.step.id);
  if (!wasDone) selectNext();
};

const toggleSkipAndAdvance = async () => {
  pinSelected();
  const wasSkipped = statusFor(selected.value.step.id) === 'skipped';
  await toggleStep(selected.value.step.id);
  if (!wasSkipped) selectNext();
};

const progressPercent = computed(() =>
  progress.value.total
    ? Math.round((progress.value.done / progress.value.total) * 100)
    : 0
);
const isComplete = computed(() => pendingSteps.value.length === 0);

const sectionProgress = section => {
  const done = section.steps.filter(
    step => statusFor(step.id) === 'done'
  ).length;
  return `${done}/${section.steps.length}`;
};

const goToHome = () =>
  router.push({ name: 'eixo_home', params: { accountId: accountId.value } });

onMounted(refreshDetection);
</script>

<template>
  <section
    class="flex flex-col w-full h-full min-h-0 overflow-y-auto bg-n-surface-1"
  >
    <div class="w-full max-w-6xl px-6 py-8 mx-auto space-y-6">
      <header
        class="relative overflow-hidden text-white rounded-lg bg-n-brand-solid dark:bg-[#172A3B] p-6 lg:p-8"
      >
        <div class="relative flex flex-wrap items-center gap-6">
          <ProgressRing :percent="progressPercent" :size="96" light />
          <div class="flex-1 min-w-[16rem]">
            <p
              class="text-xs font-medium tracking-wide uppercase text-white/85"
            >
              {{ t('SETUP_GUIDE.TITLE') }}
            </p>
            <h1 class="text-2xl font-semibold leading-snug text-white">
              {{
                isComplete
                  ? t('SETUP_GUIDE.HERO.DONE_TITLE')
                  : t('SETUP_GUIDE.HERO.TITLE', {
                      company: currentAccount?.name || '',
                    })
              }}
            </h1>
            <p class="max-w-2xl mt-1 text-sm text-white/85">
              {{
                isComplete
                  ? t('SETUP_GUIDE.HERO.DONE_SUBTITLE')
                  : t('SETUP_GUIDE.SUBTITLE')
              }}
            </p>
            <p class="mt-2 text-sm font-medium text-[#F5B841]">
              {{
                t('SETUP_GUIDE.PROGRESS', {
                  done: progress.done,
                  total: progress.total,
                })
              }}
            </p>
          </div>
          <div class="flex gap-2">
            <NextButton
              type="button"
              variant="ghost"
              color="slate"
              sm
              icon="i-lucide-refresh-cw"
              class="!text-white/80 hover:!text-white"
              :is-loading="isRefreshing"
              @click="refreshDetection"
            >
              {{ t('SETUP_GUIDE.REFRESH') }}
            </NextButton>
            <NextButton
              type="button"
              sm
              class="!bg-white !text-[#172A3B]"
              @click="goToHome"
            >
              {{ t('SETUP_GUIDE.GO_TO_DASHBOARD') }}
            </NextButton>
          </div>
        </div>
      </header>

      <div class="grid gap-6 lg:grid-cols-[20rem_1fr] items-start">
        <nav
          class="flex flex-col gap-5 p-3 border rounded-lg border-n-weak bg-n-solid-1 lg:sticky lg:top-0"
          :aria-label="t('SETUP_GUIDE.TITLE')"
        >
          <section v-for="section in sections" :key="section.id">
            <header class="flex items-center justify-between px-3 mb-1">
              <span
                class="flex items-center gap-2 text-xs font-medium tracking-wide uppercase text-n-slate-11"
              >
                <Icon :icon="section.icon" class="size-3.5" />
                {{ t(section.titleKey) }}
              </span>
              <span class="text-xs tabular-nums text-n-slate-10">
                {{ sectionProgress(section) }}
              </span>
            </header>
            <SetupGuideStep
              v-for="step in section.steps"
              :key="step.id"
              :step="step"
              :status="statusFor(step.id)"
              :is-selected="selected.step.id === step.id"
              @select="selectedId = step.id"
            />
          </section>
        </nav>

        <SetupGuideDetail
          :key="selected.step.id"
          :step="selected.step"
          :section="selected.section"
          :status="statusFor(selected.step.id)"
          :is-detected="isDetected(selected.step.id)"
          :position="selectedPosition"
          :total="orderedSteps.length"
          @open="openStep(selected.step)"
          @mark-done="markDoneAndAdvance"
          @toggle-skip="toggleSkipAndAdvance"
          @next="selectNext"
        />
      </div>
    </div>
  </section>
</template>
