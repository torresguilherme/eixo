<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import { formatCalendarDateTime } from 'dashboard/helper/calendar/constants';

const props = defineProps({
  connection: { type: Object, required: true },
  isDeleting: { type: Boolean, default: false },
});

const emit = defineEmits(['disconnect']);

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
  formatCalendarDateTime(props.connection.lastSyncedAt)
);
</script>

<template>
  <div class="flex flex-col gap-3 p-4 border rounded-xl border-n-weak">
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
        {{ connection.lastSyncError }}
      </span>
    </div>

    <div class="flex justify-end">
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
