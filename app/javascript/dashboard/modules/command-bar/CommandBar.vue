<script setup>
import { computed, onBeforeUnmount, ref, toRef, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute } from 'vue-router';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import { useTrack } from 'dashboard/composables';
import { useKeyboardEvents } from 'dashboard/composables/useKeyboardEvents';
import {
  CommandBar,
  createFrecency,
  fuzzyScore,
  useCommandBar,
} from '@chatwoot/jumpbar';
import ConversationResolveAttributesModal from 'dashboard/components-next/ConversationWorkflow/ConversationResolveAttributesModal.vue';
import { COMMAND_BAR_EVENTS } from 'dashboard/helper/AnalyticsHelper/events';
import {
  SNOOZE_CONVERSATION_PAGE,
  SNOOZE_PAGES,
  pathScopes,
} from 'dashboard/modules/command-bar/commands';
import {
  isAConversationRoute,
  isAInboxViewRoute,
} from 'dashboard/helper/routeHelpers';
import { useGoToCommands } from 'dashboard/modules/command-bar/composables/useGoToCommands';
import { useAppearanceCommands } from 'dashboard/modules/command-bar/composables/useAppearanceCommands';
import { useInboxCommands } from 'dashboard/modules/command-bar/composables/useInboxCommands';
import { useListCommands } from 'dashboard/modules/command-bar/composables/useListCommands';
import { useBulkActionCommands } from 'dashboard/modules/command-bar/composables/useBulkActionCommands';
import { useConversationCommands } from 'dashboard/modules/command-bar/composables/useConversationCommands';
import { useMacroCommands } from 'dashboard/modules/command-bar/composables/useMacroCommands';
import { useCannedResponseCommands } from 'dashboard/modules/command-bar/composables/useCannedResponseCommands';
import { useAccountCommands } from 'dashboard/modules/command-bar/composables/useAccountCommands';
import { useHelpCommands } from 'dashboard/modules/command-bar/composables/useHelpCommands';
import { useSnoozeSuggestions } from 'dashboard/modules/command-bar/composables/useSnoozeSuggestions';
import { useSearchCommands } from 'dashboard/modules/command-bar/composables/useSearchCommands';
import { useBackCommands } from 'dashboard/modules/command-bar/composables/useBackCommands';

const props = defineProps({
  isPaywalled: { type: Boolean, default: false },
});

const PREFIXES = ['@', '#', '/', '?'];
const SEARCH_DEBOUNCE = 300;
const atRoot = ({ page }) => !page;
const onSnoozePage = ({ page }) => Boolean(SNOOZE_PAGES[page]);

const store = useStore();
const route = useRoute();
const { t } = useI18n();
const bar = useCommandBar();

const currentChat = useMapGetter('getSelectedChat');
const selectedConversationIds = useMapGetter(
  'bulkActions/getSelectedConversationIds'
);
const accountId = useMapGetter('getCurrentAccountId');
const isRTL = useMapGetter('accounts/isRTL');

const { goToCommands } = useGoToCommands(toRef(props, 'isPaywalled'));
const { appearanceCommands } = useAppearanceCommands();
const { inboxCommands } = useInboxCommands();
const { listCommands } = useListCommands();
const { bulkActionCommands } = useBulkActionCommands();
const { conversationCommands } = useConversationCommands();
const { cannedResponseCommands } = useCannedResponseCommands();
const { accountCommands } = useAccountCommands();
const { helpCommands } = useHelpCommands();
const { backCommands } = useBackCommands();
const { searchSnoozeSuggestions, snoozeCommands } = useSnoozeSuggestions();
const {
  searchLoadedConversations,
  searchConversations,
  searchContacts,
  searchDeals,
  searchProposals,
  searchCompanies,
  searchPixCharges,
  searchProducts,
  searchArticles,
  searchEverything,
} = useSearchCommands();
const {
  macroCommands,
  pendingAttributes,
  submitPendingAttributes,
  dismissPendingAttributes,
} = useMacroCommands();

const resolveAttributesModalRef = ref(null);
const hasSearchError = ref(false);
const partialResultsText = computed(() => t('COMMAND_BAR.PARTIAL_RESULTS'));

const scopes = computed(() => {
  const list = ['page'];
  if (isAConversationRoute(route.name) || isAInboxViewRoute(route.name)) {
    list.push('conversation');
  }
  if (isAInboxViewRoute(route.name)) list.push('inbox_view');
  if (isAConversationRoute(route.name, true)) list.push('list');
  if (
    selectedConversationIds.value.length &&
    isAConversationRoute(route.name, true)
  ) {
    list.push('bulk');
  }
  return [...list, ...pathScopes(route.path)];
});

const scopeLabel = computed(() => {
  if (scopes.value.includes('bulk')) {
    return t('COMMAND_BAR.SELECTED_COUNT', {
      count: selectedConversationIds.value.length,
    });
  }
  if (scopes.value.includes('conversation')) {
    return currentChat.value?.meta?.sender?.name ?? '';
  }
  return '';
});

const hints = computed(() =>
  hasSearchError.value
    ? [{ keys: [], label: partialResultsText.value }]
    : [
        { keys: ['↑', '↓'], label: t('COMMAND_BAR.HINTS.NAVIGATE') },
        { keys: ['↵'], label: t('COMMAND_BAR.HINTS.SELECT') },
        bar.page.value
          ? { keys: ['⌫'], label: t('COMMAND_BAR.HINTS.BACK') }
          : { keys: ['esc'], label: t('COMMAND_BAR.HINTS.CLOSE') },
      ]
);

const sources = computed(() => {
  const general = [
    {
      id: 'goto',
      commands: ({ text }) =>
        goToCommands.value.filter(command =>
          [command.title, ...(command.keywords || [])].some(
            label => fuzzyScore(text, label, { subsequence: false }) > 0
          )
        ),
    },
    { id: 'appearance', commands: () => appearanceCommands.value },
  ];
  if (props.isPaywalled) return general;

  return [
    { id: 'conversation', commands: () => conversationCommands.value },
    { id: 'snooze', commands: snoozeCommands },
    { id: 'bulk', commands: () => bulkActionCommands.value },
    { id: 'inbox', commands: () => inboxCommands.value },
    { id: 'list', commands: () => listCommands.value },
    { id: 'macros', commands: () => macroCommands.value },
    { id: 'canned', commands: () => cannedResponseCommands.value },
    ...general,
    { id: 'account', commands: () => accountCommands.value },
    { id: 'help', commands: () => helpCommands.value },
    {
      id: 'snooze_suggestions',
      minQuery: 1,
      when: onSnoozePage,
      search: searchSnoozeSuggestions,
    },
    ...[
      {
        id: 'loaded_conversations',
        minQuery: 1,
        search: searchLoadedConversations,
      },
      {
        id: 'conversations',
        minQuery: 3,
        debounce: SEARCH_DEBOUNCE,
        search: searchConversations,
      },
      {
        id: 'contacts',
        minQuery: 3,
        debounce: SEARCH_DEBOUNCE,
        search: searchContacts,
      },
      {
        id: 'deals',
        minQuery: 2,
        debounce: SEARCH_DEBOUNCE,
        search: searchDeals,
      },
      {
        id: 'proposals',
        minQuery: 2,
        debounce: SEARCH_DEBOUNCE,
        search: searchProposals,
      },
      {
        id: 'companies',
        minQuery: 3,
        debounce: SEARCH_DEBOUNCE,
        search: searchCompanies,
      },
      {
        id: 'pix_charges',
        minQuery: 3,
        debounce: SEARCH_DEBOUNCE,
        search: searchPixCharges,
      },
      {
        id: 'products',
        minQuery: 3,
        debounce: SEARCH_DEBOUNCE,
        search: searchProducts,
      },
      {
        id: 'articles',
        minQuery: 3,
        debounce: SEARCH_DEBOUNCE,
        search: searchArticles,
      },
      { id: 'everything', minQuery: 3, search: searchEverything },
    ].map(source => ({ ...source, when: atRoot })),
  ];
});

let keepContextMenuChat = false;

bar.configure({
  prefixes: PREFIXES,
  context: () => ({ scopes: scopes.value }),
  onError: () => {
    hasSearchError.value = true;
  },
  onSelect: item => {
    // The snooze handler clears the right-clicked conversation itself once done.
    keepContextMenuChat = item.parent === SNOOZE_CONVERSATION_PAGE;
    useTrack(COMMAND_BAR_EVENTS.COMMAND_SELECTED, {
      section: item.section,
      action: item.title,
    });
  },
  onClose: () => {
    hasSearchError.value = false;
    if (!keepContextMenuChat) store.dispatch('setContextMenuChatId', null);
    keepContextMenuChat = false;
  },
});

watch(
  bar.query,
  () => {
    hasSearchError.value = false;
  },
  { flush: 'sync' }
);

watch(bar.isOpen, isOpen => {
  if (isOpen) {
    useTrack(COMMAND_BAR_EVENTS.OPENED, { page: bar.page.value?.id });
  }
});

watch(
  () => accountId.value,
  (id, previousId) => {
    if (previousId !== undefined && bar.isOpen.value) bar.close();
    bar.configure({
      frecency: createFrecency({
        key: `command_bar_usage_${id}`,
        storage: localStorage,
      }),
    });
  },
  { immediate: true }
);

let unregister = [];
watch(
  sources,
  list => {
    unregister.forEach(remove => remove());
    unregister = list.map(bar.register);
  },
  { immediate: true }
);

// Registered after the page sources so "Back to" lands below their actions.
let unregisterBack = () => {};
watch(
  () => route.fullPath,
  () => {
    unregisterBack();
    unregisterBack = bar.register({
      id: 'back',
      commands: () => (props.isPaywalled ? [] : backCommands.value),
    });
  },
  { immediate: true, flush: 'post' }
);

onBeforeUnmount(() => {
  unregister.forEach(remove => remove());
  unregisterBack();
});

watch(pendingAttributes, pending => {
  if (pending) {
    resolveAttributesModalRef.value?.open(
      pending.missing,
      pending.customAttributes
    );
  }
});

useKeyboardEvents({
  '$mod+KeyK': {
    action: event => {
      event.preventDefault();
      bar.toggle();
    },
    allowOnFocusedInput: true,
  },
});
</script>

<template>
  <CommandBar
    :placeholder="t('COMMAND_BAR.SEARCH_PLACEHOLDER')"
    :empty-text="
      hasSearchError
        ? partialResultsText
        : t('COMMAND_BAR.EMPTY', { query: bar.query.value })
    "
    :scope-label="scopeLabel"
    :hints="hints"
    :dir="isRTL ? 'rtl' : 'ltr'"
  />
  <ConversationResolveAttributesModal
    ref="resolveAttributesModalRef"
    @submit="submitPendingAttributes"
    @close="dismissPendingAttributes"
  />
</template>
