<script setup>
import { useI18n } from 'vue-i18n';
import ChannelIcon from 'dashboard/components-next/icon/ChannelIcon.vue';
import HomeCard from './HomeCard.vue';
import HomeEmptyState from './HomeEmptyState.vue';

defineProps({
  inboxes: { type: Array, default: () => [] },
  accountId: { type: [Number, String], required: true },
  isAdmin: { type: Boolean, default: false },
});

const { t } = useI18n();
</script>

<template>
  <HomeCard
    :title="t('HOME.CHANNELS.TITLE')"
    icon="i-lucide-radio-tower"
    :action-label="isAdmin && inboxes.length ? t('HOME.CHANNELS.ADD') : ''"
    :action-to="{ name: 'settings_inbox_new', params: { accountId } }"
  >
    <ul v-if="inboxes.length" class="list-none flex flex-col gap-1 -mx-2">
      <li v-for="inbox in inboxes" :key="inbox.id">
        <router-link
          :to="{
            name: 'inbox_dashboard',
            params: { accountId, inbox_id: inbox.id },
          }"
          class="flex items-center gap-3 px-2 py-2 rounded-lg hover:bg-n-alpha-1"
        >
          <span
            class="flex items-center justify-center size-8 rounded-lg bg-n-alpha-2 text-n-slate-11 shrink-0"
          >
            <ChannelIcon :inbox="inbox" use-brand-icon class="size-4" />
          </span>
          <span class="text-sm truncate text-n-slate-12">{{ inbox.name }}</span>
        </router-link>
      </li>
    </ul>
    <HomeEmptyState
      v-else
      icon="i-lucide-plug"
      :title="t('HOME.CHANNELS.EMPTY_TITLE')"
      :description="t('HOME.CHANNELS.EMPTY_DESCRIPTION')"
      :action-label="isAdmin ? t('HOME.CHANNELS.CONNECT') : ''"
      :action-to="{ name: 'settings_inbox_new', params: { accountId } }"
    />
  </HomeCard>
</template>
