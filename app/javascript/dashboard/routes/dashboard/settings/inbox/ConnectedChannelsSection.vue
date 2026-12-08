<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useMapGetter } from 'dashboard/composables/store';
import Icon from 'next/icon/Icon.vue';
import ChannelIcon from 'next/icon/ChannelIcon.vue';
import ChannelName from './components/ChannelName.vue';
import { getInboxIdentifier } from 'dashboard/helper/inbox';
import { getInboxStatus, INBOX_STATUS } from 'dashboard/helper/inboxStatus';

const { t } = useI18n();
const router = useRouter();
const inboxes = useMapGetter('inboxes/getInboxes');

// Inboxes the account has already connected, newest first and with a readable
// identifier so the rep can tell two numbers of the same channel apart.
const connectedInboxes = computed(() =>
  (inboxes.value || [])
    .map(inbox => ({
      ...inbox,
      channel_identifier: getInboxIdentifier(inbox),
      health: getInboxStatus(inbox),
    }))
    .sort((a, b) => a.name.localeCompare(b.name))
);

const BADGE_CLASS = {
  reconnect: 'bg-n-amber-3 text-n-amber-11',
  stale: 'bg-n-slate-3 text-n-slate-11',
  connected: 'bg-n-teal-3 text-n-teal-11',
};

const BADGE_ICON = {
  reconnect: 'i-lucide-triangle-alert',
  stale: 'i-lucide-message-circle-off',
  connected: 'i-lucide-check',
};

// Opening the inbox settings lands on the channel's own page, which already
// surfaces its reconnection prompt for the reconnect state. The label just makes
// the required action explicit for that state.
const openInbox = inbox =>
  router.push({ name: 'settings_inbox_show', params: { inboxId: inbox.id } });
</script>

<template>
  <section class="flex flex-col gap-3">
    <template v-if="connectedInboxes.length">
      <h2 class="text-sm font-semibold text-n-slate-12">
        {{ t('INBOX_MGMT.CONNECTED.TITLE') }}
      </h2>
      <ul class="flex flex-col gap-2">
        <li
          v-for="inbox in connectedInboxes"
          :key="inbox.id"
          class="flex items-center gap-3 p-3 rounded-xl border border-n-weak bg-n-solid-1"
        >
          <div
            class="size-10 shrink-0 grid place-items-center rounded-xl bg-n-alpha-3 ring ring-n-solid-1"
          >
            <ChannelIcon class="size-6" :inbox="inbox" />
          </div>
          <div class="flex flex-col items-start gap-0.5 min-w-0 flex-1">
            <span
              class="text-sm font-medium text-n-slate-12 truncate max-w-full"
            >
              {{ inbox.name }}
            </span>
            <div
              class="flex items-center gap-1 min-w-0 max-w-full text-xs text-n-slate-11"
            >
              <ChannelName
                :channel-type="inbox.channel_type"
                :medium="inbox.medium"
                :voice-enabled="inbox.voice_enabled"
                class="shrink-0"
              />
              <bdi
                v-if="inbox.channel_identifier"
                dir="auto"
                class="truncate ps-1 border-s border-n-weak"
                :title="inbox.channel_identifier"
              >
                {{ inbox.channel_identifier }}
              </bdi>
            </div>
          </div>
          <span
            class="shrink-0 inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-xs"
            :class="BADGE_CLASS[inbox.health.status]"
            data-test-id="inbox-status"
            :title="
              inbox.health.status === INBOX_STATUS.STALE
                ? t('INBOX_MGMT.CONNECTED.QUIET_TITLE', {
                    days: inbox.health.days,
                  })
                : undefined
            "
          >
            <Icon :icon="BADGE_ICON[inbox.health.status]" class="size-3" />
            <template v-if="inbox.health.status === INBOX_STATUS.RECONNECT">
              {{ t('INBOX_MGMT.CONNECTED.RECONNECT_REQUIRED') }}
            </template>
            <template v-else-if="inbox.health.status === INBOX_STATUS.STALE">
              {{ t('INBOX_MGMT.CONNECTED.QUIET', { days: inbox.health.days }) }}
            </template>
            <template v-else>
              {{ t('INBOX_MGMT.CONNECTED.SYNCED') }}
            </template>
          </span>
          <button
            type="button"
            class="shrink-0 text-xs text-n-blue-11 hover:underline"
            @click="openInbox(inbox)"
          >
            <template v-if="inbox.health.status === INBOX_STATUS.RECONNECT">
              {{ t('INBOX_MGMT.CONNECTED.RECONNECT') }}
            </template>
            <template v-else>
              {{ t('INBOX_MGMT.CONNECTED.MANAGE') }}
            </template>
          </button>
        </li>
      </ul>
    </template>
  </section>
</template>
