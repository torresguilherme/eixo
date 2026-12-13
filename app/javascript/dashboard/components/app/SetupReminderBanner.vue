<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import { useSetupGuideProgress } from 'dashboard/routes/dashboard/gettingStarted/useSetupGuideProgress';
import {
  isSetupReminderSnoozed,
  snoozeSetupReminder,
} from 'dashboard/routes/dashboard/gettingStarted/setupReminder';

// A notice, never a gate: while essential setup steps are pending it tells the
// administrator what is missing and links to the guide. "Remind me later"
// hides it for a few days.
const HIDDEN_ON = ['eixo_home', 'setup_guide_index'];

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const { accountId, currentAccount } = useAccount();
const { isAdmin } = useAdmin();
const { pendingEssentialSteps } = useSetupGuideProgress(currentAccount);

const snoozed = ref(false);
watch(
  accountId,
  id => {
    snoozed.value = id ? isSetupReminderSnoozed(id) : true;
  },
  { immediate: true }
);

const isOnboardingRoute = computed(() =>
  String(route.name || '').startsWith('onboarding')
);

const shouldShow = computed(
  () =>
    isAdmin.value &&
    !snoozed.value &&
    pendingEssentialSteps.value.length > 0 &&
    !HIDDEN_ON.includes(route.name) &&
    !isOnboardingRoute.value
);

const missing = computed(() =>
  pendingEssentialSteps.value.map(step => t(step.titleKey)).join(', ')
);

const openGuide = () =>
  router.push({
    name: 'setup_guide_index',
    params: { accountId: accountId.value },
  });

const remindLater = () => {
  snoozeSetupReminder(accountId.value);
  snoozed.value = true;
};
</script>

<template>
  <div
    v-if="shouldShow"
    role="status"
    class="flex flex-wrap items-center gap-x-4 gap-y-2 px-4 py-2 text-sm border-b bg-n-blue-2 border-n-blue-4 text-n-blue-12"
  >
    <Icon icon="i-lucide-rocket" class="size-4 shrink-0 text-n-blue-11" />
    <p class="flex-1 min-w-0">
      <span class="font-medium">
        {{
          t(
            'SETUP_GUIDE.REMINDER.TITLE',
            { count: pendingEssentialSteps.length },
            pendingEssentialSteps.length
          )
        }}
      </span>
      {{ t('SETUP_GUIDE.REMINDER.MISSING', { steps: missing }) }}
    </p>
    <div class="flex items-center gap-1">
      <button
        type="button"
        class="px-3 py-1 text-xs font-medium text-white rounded-md bg-n-blue-9 hover:bg-n-blue-10"
        @click="openGuide"
      >
        {{ t('SETUP_GUIDE.REMINDER.ACTION') }}
      </button>
      <button
        type="button"
        class="px-3 py-1 text-xs font-medium rounded-md text-n-blue-11 hover:bg-n-blue-3"
        @click="remindLater"
      >
        {{ t('SETUP_GUIDE.REMINDER.LATER') }}
      </button>
    </div>
  </div>
</template>
