<script setup>
import { computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useCalendarConnectionsStore } from 'dashboard/stores/calendar/connections';

import Button from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import CalendarPageLayout from '../components/CalendarPageLayout.vue';
import CalendarConnectionCard from '../components/CalendarConnectionCard.vue';

const { t } = useI18n();
const route = useRoute();

const connectionsStore = useCalendarConnectionsStore();

const connections = computed(() => connectionsStore.getConnections);
const isConfigured = computed(() => connectionsStore.isConfigured);
const uiFlags = computed(() => connectionsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !connections.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isAuthorizing = computed(() => uiFlags.value.authorizing);

const fetchConnections = async () => {
  try {
    await connectionsStore.get();
  } catch (error) {
    useAlert(error.message || t('CALENDAR.COMMON.GENERIC_ERROR'));
  }
};

const handleConnect = async () => {
  try {
    const url = await connectionsStore.authorization();
    if (url) window.location.href = url;
  } catch (error) {
    useAlert(error.message || t('CALENDAR.CONNECTIONS.CONFIGURE_ERROR'));
  }
};

const handleDisconnect = async connection => {
  try {
    await connectionsStore.delete(connection.id);
    useAlert(t('CALENDAR.CONNECTIONS.DISCONNECT_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CALENDAR.CONNECTIONS.DISCONNECT_ERROR'));
  }
};

// The OAuth callback redirects back here with a `status` query param.
const announceCallbackResult = () => {
  const { status } = route.query;
  if (status === 'connected')
    useAlert(t('CALENDAR.CONNECTIONS.CONNECT_SUCCESS'));
  if (status === 'error') useAlert(t('CALENDAR.CONNECTIONS.CONNECT_ERROR'));
};

onMounted(async () => {
  await fetchConnections();
  announceCallbackResult();
});
</script>

<template>
  <CalendarPageLayout
    :overline="t('CALENDAR.NAV.TITLE')"
    :title="t('CALENDAR.CONNECTIONS.TITLE')"
    :subtitle="t('CALENDAR.CONNECTIONS.SUBTITLE')"
  >
    <template #actions>
      <Button
        color="blue"
        icon="i-lucide-link"
        :label="t('CALENDAR.CONNECTIONS.CONNECT')"
        :is-loading="isAuthorizing"
        :disabled="!isConfigured"
        @click="handleConnect"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div
        v-if="!isLoading && !isConfigured"
        class="flex items-start gap-2 px-6 py-3 border-b text-n-amber-11 bg-n-amber-2 border-n-amber-4"
      >
        <Icon icon="i-lucide-triangle-alert" class="mt-0.5 size-4 shrink-0" />
        <p class="mb-0 text-sm">
          {{ t('CALENDAR.CONNECTIONS.NOT_CONFIGURED') }}
        </p>
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!connections.length"
        :title="t('CALENDAR.CONNECTIONS.EMPTY')"
        :subtitle="t('CALENDAR.CONNECTIONS.EMPTY_SUBTITLE')"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            color="blue"
            icon="i-lucide-link"
            :label="t('CALENDAR.CONNECTIONS.CONNECT')"
            :is-loading="isAuthorizing"
            :disabled="!isConfigured"
            @click="handleConnect"
          />
        </template>
      </EmptyStateLayout>

      <div v-else class="grid grid-cols-1 gap-4 p-6 md:grid-cols-2">
        <CalendarConnectionCard
          v-for="connection in connections"
          :key="connection.id"
          :connection="connection"
          :is-deleting="isDeleting"
          :can-connect="isConfigured"
          @disconnect="handleDisconnect"
          @reconnect="handleConnect"
        />
      </div>
    </div>
  </CalendarPageLayout>
</template>
