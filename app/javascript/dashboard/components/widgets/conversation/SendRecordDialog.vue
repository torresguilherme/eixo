<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useStore } from 'vuex';
import { useAlert } from 'dashboard/composables';
import { createPendingMessage } from 'dashboard/helper/commons';
import { useProposalsStore } from 'dashboard/stores/proposals/proposals';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import {
  proposalShareOrigin,
  proposalShareParams,
  pixChargeShareParams,
} from 'dashboard/helper/sharing/linkMessages';
import { formatProposalCurrency } from 'dashboard/helper/proposals/constants';
import {
  formatPixCurrency,
  formatPixDateTime,
} from 'dashboard/helper/pix/constants';

import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

const emit = defineEmits(['close']);

const { t } = useI18n();
const store = useStore();

const proposalsStore = useProposalsStore();
const pixChargesStore = usePixChargesStore();

// Proposals and Pix charges share the same flow: pick a record linked to the
// contact and send its public link as a conversation message. Only the store,
// labels and message template differ per kind.
const proposalSource = {
  store: proposalsStore,
  recordLabel: proposal =>
    `${proposal.number} · ${proposal.title} · ${formatProposalCurrency(
      proposal.total,
      proposal.currency
    )}`,
  buildMessage: record =>
    t(
      'PROPOSALS.SHARE.MESSAGE',
      proposalShareParams(record, proposalShareOrigin())
    ),
};

const pixSource = {
  store: pixChargesStore,
  recordLabel: charge =>
    `${charge.description || t('PIX.DETAIL.TITLE')} · ${formatPixCurrency(
      charge.amount
    )} · ${formatPixDateTime(charge.createdAt)}`,
  buildMessage: (record, origin) =>
    t('PIX.SHARE.MESSAGE', pixChargeShareParams(record, origin)),
};

const panelRef = ref(null);
const kind = ref('proposal');
const conversationId = ref(null);
const contactId = ref(null);
const selectedId = ref('');
const message = ref('');
const isSending = ref(false);

const source = computed(() =>
  kind.value === 'pix'
    ? {
        ...pixSource,
        title: t('PIX.SHARE.TITLE'),
        description: t('PIX.SHARE.DESCRIPTION'),
        empty: t('PIX.SHARE.EMPTY'),
        selectLabel: t('PIX.SHARE.SELECT_LABEL'),
        messageLabel: t('PIX.SHARE.MESSAGE_LABEL'),
        send: t('PIX.SHARE.SEND'),
        cancel: t('PIX.COMMON.CANCEL'),
        success: t('PIX.SHARE.SUCCESS'),
        sendError: t('PIX.SHARE.SEND_ERROR'),
        loadError: t('PIX.SHARE.LOAD_ERROR'),
      }
    : {
        ...proposalSource,
        title: t('PROPOSALS.SHARE.TITLE'),
        description: t('PROPOSALS.SHARE.DESCRIPTION'),
        empty: t('PROPOSALS.SHARE.EMPTY'),
        selectLabel: t('PROPOSALS.SHARE.SELECT_LABEL'),
        messageLabel: t('PROPOSALS.SHARE.MESSAGE_LABEL'),
        send: t('PROPOSALS.SHARE.SEND'),
        cancel: t('PROPOSALS.COMMON.CANCEL'),
        success: t('PROPOSALS.SHARE.SUBMITTED'),
        sendError: t('PROPOSALS.SHARE.SEND_ERROR'),
        loadError: t('PROPOSALS.SHARE.LOAD_ERROR'),
      }
);

const records = computed(() => source.value.store.records || []);
const isFetching = computed(() =>
  Boolean(source.value.store.uiFlags?.fetchingList)
);
const options = computed(() =>
  records.value.map(record => ({
    value: record.id,
    label: source.value.recordLabel(record),
  }))
);
const selectedRecord = computed(
  () =>
    records.value.find(record => record.id === Number(selectedId.value)) || null
);
const canSend = computed(
  () =>
    Boolean(selectedRecord.value) &&
    message.value.trim() !== '' &&
    !isSending.value
);

const buildDefaultMessage = () =>
  selectedRecord.value
    ? source.value.buildMessage(selectedRecord.value, window.location.origin)
    : '';

watch(selectedId, () => {
  message.value = buildDefaultMessage();
});

const fetchRecords = async () => {
  try {
    await source.value.store.get({ contact_id: contactId.value, page: 1 });
  } catch (error) {
    useAlert(error.message || source.value.loadError);
  }
};

const open = async ({
  kind: nextKind,
  conversationId: conv,
  contactId: contact,
}) => {
  kind.value = nextKind;
  conversationId.value = conv;
  contactId.value = contact;
  selectedId.value = '';
  message.value = '';
  panelRef.value?.open();
  await fetchRecords();
  selectedId.value = records.value[0]?.id ?? '';
};

const handleSend = async () => {
  if (!canSend.value) return;
  isSending.value = true;
  try {
    await store.dispatch(
      'sendMessageWithData',
      createPendingMessage({
        conversationId: conversationId.value,
        message: message.value,
      })
    );
    useAlert(source.value.success);
    panelRef.value?.close();
  } catch (error) {
    useAlert(
      error?.response?.data?.error ||
        error?.response?.data?.message ||
        source.value.sendError
    );
  } finally {
    isSending.value = false;
  }
};

defineExpose({ open });
</script>

<template>
  <SidePanel
    ref="panelRef"
    width="2xl"
    :title="source.title"
    :description="source.description"
    @close="emit('close')"
  >
    <div v-if="isFetching" class="flex items-center justify-center py-10">
      <Spinner />
    </div>

    <p
      v-else-if="!records.length"
      class="py-10 text-sm text-center text-n-slate-11"
    >
      {{ source.empty }}
    </p>

    <div v-else class="flex flex-col gap-4">
      <label class="flex flex-col gap-2">
        <span class="text-sm font-medium text-n-slate-11">
          {{ source.selectLabel }}
        </span>
        <Select
          v-model="selectedId"
          :options="options"
          :aria-label="source.selectLabel"
        />
      </label>

      <label class="flex flex-col gap-2">
        <span class="text-sm font-medium text-n-slate-11">
          {{ source.messageLabel }}
        </span>
        <textarea
          v-model="message"
          rows="6"
          class="w-full p-3 text-sm reset-base border rounded-lg border-n-weak bg-n-alpha-black2 text-n-slate-12"
        />
      </label>
    </div>

    <template #footer>
      <div class="flex justify-end gap-3">
        <Button
          variant="faded"
          color="slate"
          :label="source.cancel"
          type="button"
          @click="panelRef?.close()"
        />
        <Button
          color="blue"
          icon="i-lucide-send"
          :label="source.send"
          type="button"
          :is-loading="isSending"
          :disabled="!canSend"
          @click="handleSend"
        />
      </div>
    </template>
  </SidePanel>
</template>
