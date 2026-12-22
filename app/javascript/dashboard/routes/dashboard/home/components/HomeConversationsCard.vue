<script setup>
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import { dynamicTime } from 'shared/helpers/timeHelper';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import ChannelIcon from 'dashboard/components-next/icon/ChannelIcon.vue';
import HomeCard from './HomeCard.vue';
import HomeEmptyState from './HomeEmptyState.vue';

defineProps({
  conversations: { type: Array, default: () => [] },
  accountId: { type: [Number, String], required: true },
  hasInboxes: { type: Boolean, default: false },
  isAdmin: { type: Boolean, default: false },
});

const { t } = useI18n();
const inboxById = useMapGetter('inboxes/getInboxById');

const lastMessage = conversation => {
  const message =
    conversation.last_non_activity_message ||
    conversation.messages?.[conversation.messages.length - 1];
  if (!message) return '';
  if (message.content) return message.content;
  return message.attachments?.length ? t('HOME.CONVERSATIONS.ATTACHMENT') : '';
};
</script>

<template>
  <HomeCard
    :title="t('HOME.CONVERSATIONS.TITLE')"
    icon="i-lucide-message-circle"
    :action-label="conversations.length ? t('HOME.CONVERSATIONS.SEE_ALL') : ''"
    :action-to="{ name: 'home', params: { accountId } }"
  >
    <ul v-if="conversations.length" class="list-none flex flex-col -mx-2">
      <li v-for="conversation in conversations" :key="conversation.id">
        <router-link
          :to="{
            name: 'inbox_conversation',
            params: { accountId, conversation_id: conversation.id },
          }"
          class="flex items-center gap-3 px-2 py-2.5 rounded-lg hover:bg-n-alpha-1"
        >
          <Avatar
            :name="conversation.meta?.sender?.name || ''"
            :src="conversation.meta?.sender?.thumbnail || ''"
            :size="36"
            rounded-full
          />
          <span class="flex flex-col flex-1 min-w-0">
            <span class="flex items-center gap-2">
              <span class="text-sm font-medium truncate text-n-slate-12">
                {{ conversation.meta?.sender?.name }}
              </span>
              <ChannelIcon
                v-if="inboxById(conversation.inbox_id)?.id"
                :inbox="inboxById(conversation.inbox_id)"
                class="size-3.5 shrink-0 text-n-slate-10"
              />
            </span>
            <span class="text-xs truncate text-n-slate-11">
              {{ lastMessage(conversation) }}
            </span>
          </span>
          <span class="flex flex-col items-end gap-1 shrink-0">
            <span class="text-[11px] text-n-slate-10">
              {{ dynamicTime(conversation.last_activity_at) }}
            </span>
            <span
              v-if="conversation.unread_count"
              class="min-w-5 px-1.5 text-[11px] font-medium leading-5 text-center text-white rounded-full bg-n-brand-solid"
            >
              {{ conversation.unread_count }}
            </span>
          </span>
        </router-link>
      </li>
    </ul>

    <HomeEmptyState
      v-else-if="!hasInboxes"
      icon="i-lucide-plug"
      :title="t('HOME.CONVERSATIONS.NO_INBOX_TITLE')"
      :description="
        isAdmin
          ? t('HOME.CONVERSATIONS.NO_INBOX_DESCRIPTION')
          : t('HOME.CONVERSATIONS.NO_INBOX_DESCRIPTION_MEMBER')
      "
      :action-label="isAdmin ? t('HOME.CONVERSATIONS.CONNECT_CHANNEL') : ''"
      :action-to="{ name: 'settings_inbox_new', params: { accountId } }"
    />
    <HomeEmptyState
      v-else
      icon="i-lucide-coffee"
      :title="t('HOME.CONVERSATIONS.EMPTY_TITLE')"
      :description="t('HOME.CONVERSATIONS.EMPTY_DESCRIPTION')"
    />
  </HomeCard>
</template>
