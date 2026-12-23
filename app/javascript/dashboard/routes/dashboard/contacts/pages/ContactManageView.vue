<script setup>
import { onMounted, computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useMissingRecord } from 'dashboard/composables/useMissingRecord';
import { useAccount } from 'dashboard/composables/useAccount';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import { useRoute, useRouter } from 'vue-router';

import ContactsDetailsLayout from 'dashboard/components-next/Contacts/ContactsDetailsLayout.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import ContactDetails from 'dashboard/components-next/Contacts/Pages/ContactDetails.vue';
import TabBar from 'dashboard/components-next/tabbar/TabBar.vue';
import ContactMemory from '../../settings/aiAgent/components/ContactMemory.vue';
import ContactNotes from 'dashboard/components-next/Contacts/ContactsSidebar/ContactNotes.vue';
import ContactHistory from 'dashboard/components-next/Contacts/ContactsSidebar/ContactHistory.vue';
import ContactMedia from 'dashboard/components-next/Contacts/ContactsSidebar/ContactMedia.vue';
import ContactMerge from 'dashboard/components-next/Contacts/ContactsSidebar/ContactMerge.vue';
import ContactCustomAttributes from 'dashboard/components-next/Contacts/ContactsSidebar/ContactCustomAttributes.vue';
import ContactCommercialContext from 'dashboard/components-next/Contacts/ContactCommercialContext.vue';
import CommercialTimeline from 'dashboard/components-next/Contacts/CommercialTimeline.vue';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';

const store = useStore();
const route = useRoute();
const router = useRouter();
const { accountId, currentAccount, isCloudFeatureEnabled } = useAccount();
const hasCommercialContext = computed(() =>
  Boolean(
    currentAccount.value?.id &&
      isCloudFeatureEnabled(FEATURE_FLAGS.CRM_PIPELINE)
  )
);

const contact = useMapGetter('contacts/getContactById');
const uiFlags = useMapGetter('contacts/getUIFlags');
const role = useMapGetter('getCurrentRole');

const activeTab = ref('attributes');
const contactMergeRef = ref(null);

const isFetchingItem = computed(() => uiFlags.value.isFetchingItem);
const isMergingContact = computed(() => uiFlags.value.isMerging);
const isUpdatingContact = computed(() => uiFlags.value.isUpdating);

const contactId = computed(() => route.params.contactId);
const selectedContact = computed(() => contact.value(contactId.value));

const showSpinner = computed(
  () => isFetchingItem.value || isMergingContact.value
);

const { t } = useI18n();
const { leaveMissingRecord } = useMissingRecord();

const CONTACT_TABS_OPTIONS = [
  { key: 'ATTRIBUTES', value: 'attributes' },
  { key: 'HISTORY', value: 'history' },
  { key: 'NOTES', value: 'notes' },
  { key: 'MEDIA', value: 'media' },
  { key: 'MERGE', value: 'merge' },
];

const tabs = computed(() => {
  const options = hasCommercialContext.value
    ? [{ key: 'COMMERCIAL', value: 'commercial' }, ...CONTACT_TABS_OPTIONS]
    : CONTACT_TABS_OPTIONS;
  return options.map(tab => ({
    label:
      tab.key === 'COMMERCIAL'
        ? t('COMMERCIAL_CONTEXT.TAB')
        : t(`CONTACTS_LAYOUT.SIDEBAR.TABS.${tab.key}`),
    value: tab.value,
  }));
});

const activeTabIndex = computed(() => {
  return tabs.value.findIndex(v => v.value === activeTab.value);
});

watch(
  () => route.query.tab,
  value => {
    if (value === 'history') activeTab.value = value;
  },
  { immediate: true }
);
watch(hasCommercialContext, enabled => {
  if (!enabled && activeTab.value === 'commercial')
    activeTab.value = 'attributes';
});

const goToContactsList = () => {
  if (window.history.state?.back || window.history.length > 1) {
    router.back();
  } else {
    router.push(`/app/accounts/${route.params.accountId}/contacts?page=1`);
  }
};

const fetchContactNotes = () => {
  if (contactId.value) {
    store.dispatch('contactNotes/get', { contactId: contactId.value });
  }
};

const fetchActiveContact = async () => {
  const id = contactId.value;
  if (!id) return;

  await store.dispatch('contacts/show', { id });
  if (id !== contactId.value) return;
  if (!selectedContact.value?.id) {
    leaveMissingRecord({ name: 'contacts_dashboard_index' });
    return;
  }
  fetchContactNotes();
  await store.dispatch('contacts/fetchContactableInbox', id);
};

const handleTabChange = tab => {
  activeTab.value = tab.value;
};

const fetchContactConversations = () => {
  if (contactId.value) {
    store.dispatch('contactConversations/get', contactId.value);
  }
};

const fetchAttributes = () => {
  store.dispatch('attributes/get');
};

const toggleContactBlock = async isBlocked => {
  const ALERT_MESSAGES = {
    success: {
      block: t('CONTACTS_LAYOUT.HEADER.ACTIONS.BLOCK_SUCCESS_MESSAGE'),
      unblock: t('CONTACTS_LAYOUT.HEADER.ACTIONS.UNBLOCK_SUCCESS_MESSAGE'),
    },
    error: {
      block: t('CONTACTS_LAYOUT.HEADER.ACTIONS.BLOCK_ERROR_MESSAGE'),
      unblock: t('CONTACTS_LAYOUT.HEADER.ACTIONS.UNBLOCK_ERROR_MESSAGE'),
    },
  };

  try {
    await store.dispatch(`contacts/update`, {
      ...selectedContact.value,
      blocked: !isBlocked,
    });
    useAlert(
      isBlocked ? ALERT_MESSAGES.success.unblock : ALERT_MESSAGES.success.block
    );
  } catch (error) {
    useAlert(
      isBlocked ? ALERT_MESSAGES.error.unblock : ALERT_MESSAGES.error.block
    );
  }
};

onMounted(() => {
  fetchActiveContact();
  fetchAttributes();
});

watch(contactId, fetchActiveContact);
watch(
  [contactId, activeTab, hasCommercialContext],
  () => {
    if (activeTab.value === 'history' && !hasCommercialContext.value) {
      fetchContactConversations();
    }
  },
  { immediate: true }
);
</script>

<template>
  <div
    class="flex flex-col justify-between flex-1 h-full m-0 overflow-auto bg-n-surface-1"
  >
    <ContactsDetailsLayout
      :button-label="$t('CONTACTS_LAYOUT.HEADER.SEND_MESSAGE')"
      :selected-contact="selectedContact"
      is-detail-view
      :show-pagination-footer="false"
      :is-updating="isUpdatingContact"
      @go-to-contacts-list="goToContactsList"
      @toggle-block="toggleContactBlock"
    >
      <div
        v-if="showSpinner"
        class="flex items-center justify-center py-10 text-n-slate-11"
      >
        <Spinner />
      </div>
      <ContactDetails
        v-else-if="selectedContact"
        :key="contactId"
        :selected-contact="selectedContact"
        @go-to-contacts-list="goToContactsList"
      />
      <template #sidebarHeader>
        <div class="px-6 pt-6 pb-3">
          <TabBar
            :key="tabs.length"
            :tabs="tabs"
            :initial-active-tab="activeTabIndex"
            class="w-full overflow-x-auto [&>button]:shrink-0 [&>button]:px-2 bg-n-alpha-black2"
            @tab-changed="handleTabChange"
          />
        </div>
      </template>
      <template #sidebar>
        <div
          v-if="isFetchingItem"
          class="flex items-center justify-center py-10 text-n-slate-11"
        >
          <Spinner />
        </div>
        <template v-else>
          <ContactCommercialContext
            v-if="
              activeTab === 'commercial' &&
              selectedContact?.id &&
              hasCommercialContext
            "
            :account-id="accountId"
            :contact-id="contactId"
          />
          <ContactCustomAttributes
            v-if="activeTab === 'attributes'"
            :selected-contact="selectedContact"
          />
          <ContactMemory
            v-if="
              activeTab === 'attributes' &&
              role === 'administrator' &&
              selectedContact?.id
            "
            :key="contactId"
            :contact-id="Number(contactId)"
          />
          <ContactNotes v-if="activeTab === 'notes'" :key="contactId" />
          <CommercialTimeline
            v-if="
              activeTab === 'history' &&
              selectedContact?.id &&
              hasCommercialContext
            "
            :contact-id="contactId"
          />
          <ContactHistory
            v-else-if="activeTab === 'history' && !hasCommercialContext"
            :key="contactId"
          />
          <ContactMedia v-if="activeTab === 'media'" :key="contactId" />
          <ContactMerge
            v-if="activeTab === 'merge'"
            :key="contactId"
            ref="contactMergeRef"
            :selected-contact="selectedContact"
            @go-to-contacts-list="goToContactsList"
            @reset-tab="handleTabChange(CONTACT_TABS_OPTIONS[0])"
          />
        </template>
      </template>
    </ContactsDetailsLayout>
  </div>
</template>
