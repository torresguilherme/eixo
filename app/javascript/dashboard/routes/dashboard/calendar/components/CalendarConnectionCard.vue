<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  formatCalendarDateTime,
  syncErrorKey,
} from 'dashboard/helper/calendar/constants';

const props = defineProps({
  connection: { type: Object, required: true },
  isDeleting: { type: Boolean, default: false },
  canConnect: { type: Boolean, default: true },
});

const emit = defineEmits(['disconnect', 'reconnect']);

const { t } = useI18n();

const STATUS_COLORS = {
  connected: 'teal',
  disconnected: 'slate',
  error: 'ruby',
};

const statusColor = computed(
  () => STATUS_COLORS[props.connection.status] || 'slate'
);

const connectionStatusKey = status =>
  `CALENDAR.CONNECTIONS.STATUS.${String(status || '').toUpperCase()}`;

const statusLabel = computed(() =>
  t(connectionStatusKey(props.connection.status))
);

const lastSyncedAt = computed(() =>
  formatCalendarDateTime(
    props.connection.lastSyncedAt && props.connection.lastSyncedAt * 1000
  )
);
</script>

<template>
  <div class="flex flex-col gap-3 p-4 border rounded-lg border-n-weak">
    <div class="flex items-start justify-between gap-3">
      <div class="flex items-center min-w-0 gap-3">
        <span
          class="flex items-center justify-center shrink-0 size-10 rounded-lg bg-n-alpha-2"
        >
          <Icon icon="i-logos-google-icon" class="size-5" />
        </span>
        <div class="min-w-0">
          <p class="mb-0 font-medium truncate text-n-slate-12">
            {{ connection.email || t('CALENDAR.CONNECTIONS.UNKNOWN_EMAIL') }}
          </p>
          <p class="mb-0 text-sm truncate text-n-slate-11">
            {{ t('CALENDAR.CONNECTIONS.PROVIDER_GOOGLE') }}
          </p>
        </div>
      </div>
      <WootLabel compact :label="statusLabel" :color="statusColor" />
    </div>

    <div class="flex flex-col gap-1 text-sm text-n-slate-11">
      <span>
        {{ t('CALENDAR.CONNECTIONS.LAST_SYNCED_AT', { date: lastSyncedAt }) }}
      </span>
      <span v-if="connection.lastSyncError" class="text-n-ruby-11">
        {{ t(syncErrorKey(connection.lastSyncError)) }}
      </span>
    </div>

    <div class="flex flex-wrap justify-end gap-2">
      <Button
        v-if="connection.status === 'error'"
        size="sm"
        icon="i-lucide-link"
        :disabled="!canConnect"
        :label="t('CALENDAR.CONNECTIONS.RECONNECT')"
        @click="emit('reconnect')"
      />
      <ConfirmButton
        variant="ghost"
        color="slate"
        confirm-color="ruby"
        size="sm"
        icon="i-lucide-unplug"
        :is-loading="isDeleting"
        :label="t('CALENDAR.CONNECTIONS.DISCONNECT')"
        @click="emit('disconnect', connection)"
      />
    </div>
  </div>
</template>
