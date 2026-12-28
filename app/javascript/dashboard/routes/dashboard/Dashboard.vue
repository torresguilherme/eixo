<script>
import { defineAsyncComponent, ref, computed, provide, watch } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import HostedDemoBanner from './hostedDemo/HostedDemoBanner.vue';
import HostedDemoOrientation from './hostedDemo/HostedDemoOrientation.vue';
import {
  HOSTED_DEMO_CONTEXT,
  HOSTED_DEMO_DATA_ROUTE,
  HOSTED_DEMO_STATUS,
  canOpenDemoRoute,
  useHostedDemo,
} from './hostedDemo/useHostedDemo';

import NextSidebar from 'next/sidebar/Sidebar.vue';
import WootKeyShortcutModal from 'dashboard/components/widgets/modal/WootKeyShortcutModal.vue';
import AddAccountModal from 'dashboard/components/app/AddAccountModal.vue';
import CommandBar from 'dashboard/modules/command-bar/CommandBar.vue';
import UpgradePage from 'dashboard/routes/dashboard/upgrade/UpgradePage.vue';

import { useUISettings } from 'dashboard/composables/useUISettings';
import { useAccount } from 'dashboard/composables/useAccount';
import { useRingingCallsOnLoad } from 'dashboard/composables/useRingingCallsOnLoad';
import { useWindowSize } from '@vueuse/core';

import wootConstants from 'dashboard/constants/globals';
import { isUpgradePageBypassRoute } from 'dashboard/helper/routeHelpers';

const FloatingCallWidget = defineAsyncComponent(
  () => import('dashboard/components-next/call/FloatingCallWidget.vue')
);

import CopilotLauncher from 'dashboard/components-next/copilot/CopilotLauncher.vue';
import CopilotContainer from 'dashboard/components/copilot/CopilotContainer.vue';

import MobileSidebarLauncher from 'dashboard/components-next/sidebar/MobileSidebarLauncher.vue';
import { useCallsStore } from 'dashboard/stores/calls';

export default {
  components: {
    NextSidebar,
    CommandBar,
    WootKeyShortcutModal,
    AddAccountModal,
    UpgradePage,
    CopilotLauncher,
    CopilotContainer,
    FloatingCallWidget,
    MobileSidebarLauncher,
    HostedDemoBanner,
    HostedDemoOrientation,
  },
  setup() {
    const upgradePageRef = ref(null);
    const { uiSettings, updateUISettings } = useUISettings();
    const { accountId } = useAccount();
    const { width: windowWidth } = useWindowSize();
    const callsStore = useCallsStore();
    useRingingCallsOnLoad();
    const route = useRoute();
    const router = useRouter();
    const hostedDemo =
      window.chatwootConfig?.hostedDemoEnabled === true
        ? useHostedDemo(accountId)
        : null;
    provide(HOSTED_DEMO_CONTEXT, hostedDemo);
    const demo = computed(() => hostedDemo?.demo.value);
    const isRestrictedDemo = computed(
      () => demo.value && demo.value.status !== HOSTED_DEMO_STATUS.ACTIVE
    );
    const canShowCurrentRoute = computed(() =>
      canOpenDemoRoute(demo.value?.status, route.name)
    );
    watch(canShowCurrentRoute, canShow => {
      if (!canShow) router.replace({ name: HOSTED_DEMO_DATA_ROUTE });
    });

    return {
      uiSettings,
      updateUISettings,
      accountId,
      upgradePageRef,
      windowWidth,
      demo,
      hostedDemoEnabled: Boolean(hostedDemo),
      isRestrictedDemo,
      canShowCurrentRoute,
      hasActiveCall: computed(() => callsStore.hasActiveCall),
      hasIncomingCall: computed(() => callsStore.hasIncomingCall),
    };
  },
  data() {
    return {
      showAccountModal: false,
      showCreateAccountModal: false,
      showShortcutModal: false,
      isMobileSidebarOpen: false,
    };
  },
  computed: {
    isSmallScreen() {
      return this.windowWidth < wootConstants.SMALL_SCREEN_BREAKPOINT;
    },
    showUpgradePage() {
      return !this.demo && this.upgradePageRef?.shouldShowUpgradePage;
    },
    isAccountPaywalled() {
      return this.upgradePageRef?.isAccountPaywalled;
    },
    bypassUpgradePage() {
      return isUpgradePageBypassRoute(this.$route.name);
    },
    previouslyUsedDisplayType() {
      const {
        previously_used_conversation_display_type: conversationDisplayType,
      } = this.uiSettings;
      return conversationDisplayType;
    },
  },
  watch: {
    // On a phone the menu covers the page: once a menu item opens another
    // page, close it so the person sees where they landed.
    '$route.path': function closeMenuAfterNavigation() {
      this.closeMobileSidebar();
    },
    isSmallScreen: {
      handler() {
        const { LAYOUT_TYPES } = wootConstants;
        if (window.innerWidth <= wootConstants.SMALL_SCREEN_BREAKPOINT) {
          this.updateUISettings({
            conversation_display_type: LAYOUT_TYPES.EXPANDED,
          });
        } else {
          this.updateUISettings({
            conversation_display_type: this.previouslyUsedDisplayType,
          });
        }
      },
      immediate: true,
    },
  },
  methods: {
    toggleMobileSidebar() {
      this.isMobileSidebarOpen = !this.isMobileSidebarOpen;
    },
    closeMobileSidebar() {
      this.isMobileSidebarOpen = false;
    },
    openCreateAccountModal() {
      this.showAccountModal = false;
      this.showCreateAccountModal = true;
    },
    closeCreateAccountModal() {
      this.showCreateAccountModal = false;
    },
    toggleAccountModal() {
      this.showAccountModal = !this.showAccountModal;
    },
    toggleKeyShortcutModal() {
      this.showShortcutModal = true;
    },
    closeKeyShortcutModal() {
      this.showShortcutModal = false;
    },
  },
};
</script>

<template>
  <div class="flex flex-grow overflow-hidden text-n-slate-12">
    <NextSidebar
      :is-mobile-sidebar-open="isMobileSidebarOpen"
      @toggle-account-modal="toggleAccountModal"
      @open-key-shortcut-modal="toggleKeyShortcutModal"
      @close-key-shortcut-modal="closeKeyShortcutModal"
      @show-create-account-modal="openCreateAccountModal"
      @close-mobile-sidebar="closeMobileSidebar"
    />

    <main
      class="relative flex flex-1 h-full w-full min-h-0 px-0 overflow-hidden bg-n-surface-1 md:h-auto md:self-stretch md:my-2 md:me-2 md:rounded-xl md:outline md:outline-1 md:outline-n-weak md:shadow-[0_1px_3px_rgba(0,0,0,0.06),0_8px_24px_-12px_rgba(0,0,0,0.08)]"
    >
      <UpgradePage
        v-show="showUpgradePage"
        ref="upgradePageRef"
        :bypass-upgrade-page="bypassUpgradePage"
      >
        <MobileSidebarLauncher
          :is-mobile-sidebar-open="isMobileSidebarOpen"
          @toggle="toggleMobileSidebar"
        />
      </UpgradePage>
      <template v-if="!showUpgradePage">
        <div
          v-if="hostedDemoEnabled"
          class="flex min-h-0 min-w-0 flex-1 flex-col"
        >
          <HostedDemoBanner v-if="demo" :demo="demo" />
          <HostedDemoOrientation
            v-if="demo && !isRestrictedDemo && $route.name === 'eixo_home'"
            :key="accountId"
            :account-id="accountId"
          />
          <div
            v-if="canShowCurrentRoute"
            class="relative flex min-h-0 min-w-0 flex-1"
          >
            <router-view />
          </div>
        </div>
        <router-view v-else />
        <CopilotLauncher v-if="!isRestrictedDemo" />
        <MobileSidebarLauncher
          :is-mobile-sidebar-open="isMobileSidebarOpen"
          @toggle="toggleMobileSidebar"
        />
        <CopilotContainer v-if="!isRestrictedDemo" />
        <FloatingCallWidget
          v-if="!isRestrictedDemo && (hasActiveCall || hasIncomingCall)"
        />
      </template>
      <CommandBar :is-paywalled="isAccountPaywalled" />
      <AddAccountModal
        :show="showCreateAccountModal"
        @close-account-create-modal="closeCreateAccountModal"
      />
      <WootKeyShortcutModal
        v-model:show="showShortcutModal"
        @close="closeKeyShortcutModal"
        @clickaway="closeKeyShortcutModal"
      />
    </main>
  </div>
</template>
