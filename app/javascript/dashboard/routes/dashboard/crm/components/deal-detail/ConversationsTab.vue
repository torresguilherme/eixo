<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import CrmDealConversationsAPI from 'dashboard/api/crm/dealConversations';

import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

const props = defineProps({
  dealId: { type: [Number, String], required: true },
});

const { t } = useI18n();
const { accountScopedRoute } = useAccount();

const conversations = ref([]);
const conversationId = ref('');
const uiFlags = ref({ fetching: false, adding: false, removingId: null });

const hasConversations = computed(() => conversations.value.length > 0);

const fetchConversations = async () => {
  uiFlags.value = { ...uiFlags.value, fetching: true };
  try {
    const { data } = await CrmDealConversationsAPI.get(props.dealId);
    conversations.value = camelcaseKeys(data.payload || [], { deep: true });
  } catch {
    useAlert(t('CRM.COMMON.GENERIC_ERROR'));
  } finally {
    uiFlags.value = { ...uiFlags.value, fetching: false };
  }
};

const handleAdd = async () => {
  const id = Number(conversationId.value);
  if (!id) {
    useAlert(t('CRM.DEAL_DETAIL.CONVERSATIONS.INVALID_ID'));
    return;
  }

  uiFlags.value = { ...uiFlags.value, adding: true };
  try {
    await CrmDealConversationsAPI.create(props.dealId, {
      conversation_display_id: id,
    });
    conversationId.value = '';
    useAlert(t('CRM.DEAL_DETAIL.CONVERSATIONS.ADD_SUCCESS'));
    await fetchConversations();
  } catch (error) {
    useAlert(
      error?.response?.data?.message ||
        t('CRM.DEAL_DETAIL.CONVERSATIONS.ADD_ERROR')
    );
  } finally {
    uiFlags.value = { ...uiFlags.value, adding: false };
  }
};

const handleRemove = async conversation => {
  uiFlags.value = { ...uiFlags.value, removingId: conversation.id };
  try {
    await CrmDealConversationsAPI.delete(props.dealId, conversation.id);
    useAlert(t('CRM.DEAL_DETAIL.CONVERSATIONS.REMOVE_SUCCESS'));
    await fetchConversations();
  } catch (error) {
    useAlert(
      error?.response?.data?.message ||
        t('CRM.DEAL_DETAIL.CONVERSATIONS.REMOVE_ERROR')
    );
  } finally {
    uiFlags.value = { ...uiFlags.value, removingId: null };
  }
};

onMounted(fetchConversations);
</script>

<template>
  <section class="p-6 border rounded-lg border-n-weak bg-n-solid-1">
    <div class="flex flex-col gap-4">
      <h3 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CRM.DEAL_DETAIL.CONVERSATIONS.TITLE') }}
      </h3>

      <div class="flex flex-wrap items-end gap-2">
        <Input
          v-model="conversationId"
          type="number"
          size="sm"
          class="w-48"
          :label="t('CRM.DEAL_DETAIL.CONVERSATIONS.CONVERSATION_ID')"
          placeholder="123"
          @enter="handleAdd"
        />
        <Button
          color="blue"
          size="sm"
          icon="i-lucide-plus"
          :label="t('CRM.DEAL_DETAIL.CONVERSATIONS.ASSOCIATE')"
          :is-loading="uiFlags.adding"
          @click="handleAdd"
        />
      </div>

      <div v-if="uiFlags.fetching" class="flex justify-center py-8">
        <Spinner />
      </div>

      <p
        v-else-if="!hasConversations"
        class="py-8 mb-0 text-sm text-center text-n-slate-11"
      >
        {{ t('CRM.DEAL_DETAIL.CONVERSATIONS.EMPTY') }}
      </p>

      <ul v-else class="flex flex-col gap-2 m-0 list-none">
        <li
          v-for="conversation in conversations"
          :key="conversation.id"
          class="flex items-center justify-between gap-3 px-3 py-2 border rounded-lg border-n-weak"
        >
          <span class="text-sm text-n-slate-12">
            #{{ conversation.conversationDisplayId }}
          </span>
          <div class="flex items-center gap-1">
            <Button
              variant="ghost"
              color="slate"
              size="xs"
              icon="i-lucide-external-link"
              :label="t('CRM.DEAL_DETAIL.CONVERSATIONS.OPEN')"
              @click="
                $router.push(
                  accountScopedRoute('inbox_conversation', {
                    conversation_id: conversation.conversationDisplayId,
                  })
                )
              "
            />
            <Button
              variant="ghost"
              color="ruby"
              size="xs"
              icon="i-lucide-unlink"
              :label="t('CRM.DEAL_DETAIL.CONVERSATIONS.REMOVE')"
              :is-loading="uiFlags.removingId === conversation.id"
              @click="handleRemove(conversation)"
            />
          </div>
        </li>
      </ul>
    </div>
  </section>
</template>
