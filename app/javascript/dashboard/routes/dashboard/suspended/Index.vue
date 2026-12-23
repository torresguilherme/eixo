<script setup>
import EmptyState from 'dashboard/components/widgets/EmptyState.vue';
import Auth from 'dashboard/api/auth';
import NextButton from 'dashboard/components-next/button/Button.vue';
import { computed, onMounted } from 'vue';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAccount } from 'dashboard/composables/useAccount';
import { useMapGetter } from 'dashboard/composables/store';

const { isAdmin } = useAdmin();
const isOnChatwootCloud = useMapGetter('globalConfig/isOnChatwootCloud');

const globalConfig = useMapGetter('globalConfig/get');
// The button opens the support widget, which exists only when it is configured.
const hasSupportWidget = computed(
  () => !!globalConfig.value.chatwootInboxToken
);

const showBillingLink = computed(
  () => isAdmin.value && isOnChatwootCloud.value
);

const currentUser = useMapGetter('getCurrentUser');
const { accountId } = useAccount();
const otherAccounts = computed(() =>
  (currentUser.value.accounts || []).filter(
    ({ id, status }) => id !== accountId.value && status === 'active'
  )
);

const toggleSupportWidgetVisibility = () => {
  if (window.$chatwoot) {
    window.$chatwoot.toggleBubbleVisibility('show');
  }
};

const toggleSupportWidget = () => {
  if (window.$chatwoot) {
    window.$chatwoot.toggle();
  }
};

const setupListenerForWidgetEvent = () => {
  window.addEventListener('chatwoot:on-message', () => {
    toggleSupportWidgetVisibility();
  });
};

onMounted(() => {
  toggleSupportWidgetVisibility();
  setupListenerForWidgetEvent();
});
</script>

<template>
  <div class="items-center bg-n-slate-2 flex justify-center h-full w-full">
    <EmptyState
      class="max-w-lg"
      :title="$t('APP_GLOBAL.ACCOUNT_SUSPENDED.TITLE')"
      :message="$t('APP_GLOBAL.ACCOUNT_SUSPENDED.MESSAGE')"
    >
      <div class="flex flex-col items-center gap-3 mt-4">
        <NextButton
          v-if="hasSupportWidget"
          icon="i-lucide-life-buoy"
          :label="$t('SIDEBAR_ITEMS.CONTACT_SUPPORT')"
          @click="toggleSupportWidget"
        />
        <router-link
          v-if="showBillingLink"
          :to="{ name: 'billing_settings_index' }"
          class="text-sm text-n-slate-11 hover:text-n-slate-12 hover:underline"
        >
          {{ $t('APP_GLOBAL.ACCOUNT_SUSPENDED.MANAGE_BILLING') }}
        </router-link>
        <a
          v-for="account in otherAccounts"
          :key="account.id"
          :href="`/app/accounts/${account.id}/dashboard`"
          class="text-sm text-n-slate-11 hover:text-n-slate-12 hover:underline"
        >
          {{
            $t('APP_GLOBAL.ACCOUNT_SUSPENDED.OPEN_OTHER', {
              name: account.name,
            })
          }}
        </a>
        <NextButton
          slate
          faded
          icon="i-lucide-log-out"
          :label="$t('SIDEBAR_ITEMS.LOGOUT')"
          @click="Auth.logout()"
        />
      </div>
    </EmptyState>
  </div>
</template>
