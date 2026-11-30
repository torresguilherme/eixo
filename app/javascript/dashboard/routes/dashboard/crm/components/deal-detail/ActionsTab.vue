<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { CRM_DEAL_STATUSES } from 'dashboard/helper/crm/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import LoseDealDialog from './LoseDealDialog.vue';
import ReopenDealDialog from './ReopenDealDialog.vue';

const props = defineProps({
  deal: { type: Object, required: true },
  stages: { type: Array, default: () => [] },
  lossReasons: { type: Array, default: () => [] },
});

const emit = defineEmits(['edit', 'deleted']);

const { t } = useI18n();
const dealsStore = useCrmDealsStore();
const { isAdmin } = useAdmin();

const loseDialogRef = ref(null);
const reopenDialogRef = ref(null);

const isOpen = computed(() => props.deal.status === CRM_DEAL_STATUSES.OPEN);
const uiFlags = computed(() => dealsStore.getUIFlags);

const handleWon = async () => {
  try {
    await dealsStore.close(props.deal.id, { status: CRM_DEAL_STATUSES.WON });
    useAlert(t('CRM.DEAL_DETAIL.WON_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.ACTION_ERROR'));
  }
};

const handleLose = async payload => {
  try {
    await dealsStore.close(props.deal.id, {
      status: CRM_DEAL_STATUSES.LOST,
      ...payload,
    });
    useAlert(t('CRM.DEAL_DETAIL.LOST_SUCCESS'));
    loseDialogRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.ACTION_ERROR'));
  }
};

const handleReopen = async payload => {
  try {
    await dealsStore.reopen(props.deal.id, payload);
    useAlert(t('CRM.DEAL_DETAIL.REOPEN_SUCCESS'));
    reopenDialogRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.ACTION_ERROR'));
  }
};

const handleDelete = async () => {
  try {
    await dealsStore.delete(props.deal.id);
    useAlert(t('CRM.DEAL_DETAIL.DELETE_SUCCESS'));
    emit('deleted');
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.DELETE_ERROR'));
  }
};
</script>

<template>
  <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
    <h3 class="mb-1 text-base font-medium text-n-slate-12">
      {{ t('CRM.DEAL_DETAIL.TABS.ACTIONS') }}
    </h3>
    <p class="mb-4 text-sm text-n-slate-11">
      {{
        isOpen
          ? t('CRM.DEAL_DETAIL.ACTIONS.OPEN_HINT')
          : t('CRM.DEAL_DETAIL.ACTIONS.CLOSED_HINT')
      }}
    </p>

    <div class="grid grid-cols-1 gap-3 sm:grid-cols-2">
      <div class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.EDIT') }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.EDIT_HINT') }}
        </span>
        <Button
          class="self-start mt-2"
          variant="faded"
          color="slate"
          size="sm"
          icon="i-lucide-pencil"
          :label="t('CRM.DEAL_DETAIL.ACTIONS.EDIT')"
          @click="emit('edit')"
        />
      </div>

      <div
        v-if="isOpen"
        class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak"
      >
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.WON') }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.WON_HINT') }}
        </span>
        <Button
          class="self-start mt-2"
          color="teal"
          size="sm"
          icon="i-lucide-trophy"
          :label="t('CRM.DEAL_DETAIL.ACTIONS.WON')"
          :is-loading="uiFlags.closingItem"
          @click="handleWon"
        />
      </div>

      <div
        v-if="isOpen"
        class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak"
      >
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.LOST') }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.LOST_HINT') }}
        </span>
        <Button
          class="self-start mt-2"
          color="ruby"
          size="sm"
          icon="i-lucide-x-circle"
          :label="t('CRM.DEAL_DETAIL.ACTIONS.LOST')"
          @click="loseDialogRef?.open()"
        />
      </div>

      <div
        v-if="!isOpen"
        class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak"
      >
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.REOPEN') }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.REOPEN_HINT') }}
        </span>
        <Button
          class="self-start mt-2"
          color="blue"
          size="sm"
          icon="i-lucide-rotate-ccw"
          :label="t('CRM.DEAL_DETAIL.ACTIONS.REOPEN')"
          @click="reopenDialogRef?.open()"
        />
      </div>

      <div
        v-if="isAdmin"
        class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak"
      >
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.DELETE') }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{ t('CRM.DEAL_DETAIL.ACTIONS.DELETE_HINT') }}
        </span>
        <ConfirmButton
          class="self-start mt-2"
          color="ruby"
          confirm-color="ruby"
          size="sm"
          icon="i-lucide-trash-2"
          :label="t('CRM.DEAL_DETAIL.ACTIONS.DELETE')"
          :is-loading="uiFlags.deletingItem"
          @click="handleDelete"
        />
      </div>
    </div>

    <LoseDealDialog
      ref="loseDialogRef"
      :loss-reasons="lossReasons"
      :is-submitting="uiFlags.closingItem"
      @submit="handleLose"
    />
    <ReopenDealDialog
      ref="reopenDialogRef"
      :stages="stages"
      :is-submitting="uiFlags.reopeningItem"
      @submit="handleReopen"
    />
  </section>
</template>
