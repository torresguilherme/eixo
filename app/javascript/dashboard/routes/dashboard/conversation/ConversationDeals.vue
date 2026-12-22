<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useStore } from 'vuex';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import CrmDealConversationsAPI from 'dashboard/api/crm/dealConversations';
import PixChargesAPI from 'dashboard/api/pix/charges';
import camelcaseKeys from 'camelcase-keys';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import { emitter } from 'shared/helpers/mitt';
import { pixChargeShareParams } from 'dashboard/helper/sharing/linkMessages';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import { CRM_STAGE_TYPES } from 'dashboard/helper/crm/constants';
import {
  buildDealCreateParams,
  buildMoveParams,
} from 'dashboard/helper/crm/dealPayload';
import Button from 'dashboard/components-next/button/Button.vue';
import ContactCommercialContext from 'dashboard/components-next/Contacts/ContactCommercialContext.vue';
import PixChargeFormDialog from '../pix/components/PixChargeFormDialog.vue';

const props = defineProps({
  conversationId: { type: [Number, String], required: true },
  contactId: { type: [Number, String], required: true },
  contactName: { type: String, default: '' },
});
const { t } = useI18n();
const router = useRouter();
const { accountId, accountScopedRoute } = useAccount();
const pipelinesStore = useCrmPipelinesStore();
const chargesStore = usePixChargesStore();
const store = useStore();

const isCreateOpen = ref(false);
const isCreating = ref(false);
const isPreparing = ref(false);
const draftName = ref('');
const draftValue = ref('');
const movingId = ref(null);
const pixDialog = ref(null);
const billingDeal = ref(null);
const isLoadingReceiver = ref(false);
const isBilling = ref(false);
const receiver = computed(() => chargesStore.getReceiver);
const pipeline = computed(() => pipelinesStore.getDefaultPipeline);
const stage = computed(() =>
  pipeline.value?.pipelineStages?.find(
    item => item.stageType === CRM_STAGE_TYPES.OPEN
  )
);

const openCreate = async () => {
  isPreparing.value = true;
  try {
    await pipelinesStore.ensureLoaded();
    if (!stage.value) {
      await router.push(accountScopedRoute('crm_pipeline_index'));
      return;
    }
    draftName.value = props.contactName || t('CONVERSATION_DEALS.DEFAULT_NAME');
    draftValue.value = '';
    isCreateOpen.value = true;
  } catch {
    useAlert(t('CRM.FORM.SAVE_ERROR'));
  } finally {
    isPreparing.value = false;
  }
};

const createDeal = async selectDeal => {
  if (isCreating.value || !stage.value) return;
  const { contactId, conversationId } = props;
  const assigneeId = store.getters.getSelectedChat?.meta?.assignee?.id;
  isCreating.value = true;
  try {
    const { data } = await CrmDealsAPI.create(
      buildDealCreateParams({
        name:
          draftName.value.trim() ||
          props.contactName ||
          t('CONVERSATION_DEALS.DEFAULT_NAME'),
        value: draftValue.value,
        pipelineId: pipeline.value.id,
        pipelineStageId: stage.value.id,
        contactId,
        assigneeId,
      })
    );
    isCreateOpen.value = false;
    const dealId = data.payload.id;
    try {
      await CrmDealConversationsAPI.create(dealId, {
        conversation_display_id: conversationId,
      });
      useAlert(t('CONVERSATION_DEALS.CREATED'));
    } catch {
      useAlert(t('COMMERCIAL_CONTEXT.DEAL_LINK_ERROR'));
    }
    await selectDeal(dealId);
  } catch {
    useAlert(t('CRM.FORM.SAVE_ERROR'));
  } finally {
    isCreating.value = false;
  }
};

const moveDeal = async (deal, target, refresh) => {
  if (movingId.value || target === deal.stage?.id) return;
  movingId.value = deal.id;
  try {
    await CrmDealsAPI.move(
      deal.id,
      buildMoveParams({ pipelineStageId: target })
    );
    await refresh();
    useAlert(t('CRM.PIPELINE.MOVE_SUCCESS'));
  } catch {
    useAlert(t('CRM.PIPELINE.MOVE_ERROR'));
    await refresh();
  } finally {
    movingId.value = null;
  }
};

const openBilling = async (active, refresh) => {
  const { deal, payment } = active;
  isLoadingReceiver.value = true;
  try {
    await chargesStore.fetchReceiver();
    billingDeal.value = { deal, refresh };
    pixDialog.value?.open({
      charge: {
        description: deal.name,
        amount: payment.remainingAmount || undefined,
      },
    });
  } catch {
    useAlert(t('COMMERCIAL_CONTEXT.PREPARE_PIX_ERROR'));
  } finally {
    isLoadingReceiver.value = false;
  }
};

const draftPix = charge => {
  if (
    String(store.getters.getSelectedChat?.id) !== String(props.conversationId)
  ) {
    return;
  }
  const context = pixChargeShareParams(charge, window.location.origin);
  emitter.emit(BUS_EVENTS.DRAFT_COMMERCIAL_REPLY, {
    conversationId: props.conversationId,
    content: t('PIX.SHARE.MESSAGE', context),
  });
};

const createCharge = async ({ payload }) => {
  if (!billingDeal.value || isBilling.value) return;
  const { deal, refresh } = billingDeal.value;
  isBilling.value = true;
  try {
    const { data } = await PixChargesAPI.create({
      pix_charge: { ...payload, deal_id: deal.id, contact_id: deal.contactId },
    });
    pixDialog.value?.close();
    draftPix(camelcaseKeys(data.payload));
    await refresh();
  } catch {
    useAlert(t('COMMERCIAL_CONTEXT.PREPARE_PIX_ERROR'));
  } finally {
    isBilling.value = false;
  }
};
</script>

<template>
  <ContactCommercialContext
    :account-id="accountId"
    :contact-id="contactId"
    :conversation-id="conversationId"
  >
    <template #dealActions="{ active, refresh, modules }">
      <div class="flex flex-wrap items-end gap-2">
        <label
          v-if="active.deal.status === 'open'"
          class="flex min-w-0 basis-full flex-col gap-1 text-xs text-n-slate-11"
        >
          {{ t('COMMERCIAL_CONTEXT.CHANGE_STAGE') }}
          <select
            :aria-label="t('COMMERCIAL_CONTEXT.CHANGE_STAGE')"
            :value="active.deal.stage?.id"
            :disabled="Boolean(movingId)"
            class="mb-0 min-w-0 rounded-md border border-n-weak bg-n-alpha-1 text-sm text-n-slate-12"
            @change="
              moveDeal(active.deal, Number($event.target.value), refresh)
            "
          >
            <option
              v-for="option in active.stages.filter(
                item => item.stageType === CRM_STAGE_TYPES.OPEN
              )"
              :key="option.id"
              :value="option.id"
            >
              {{ option.name }}
            </option>
          </select>
        </label>
        <RouterLink
          v-if="modules.proposals && active.deal.status === 'open'"
          :to="
            accountScopedRoute(
              'proposal_new_index',
              {},
              { dealId: active.deal.id, conversationId }
            )
          "
          class="inline-flex min-h-8 items-center py-1 text-sm text-n-brand hover:underline"
        >
          {{ t('COMMERCIAL_CONTEXT.ADD_PROPOSAL') }}
        </RouterLink>
        <Button
          v-if="
            modules.pix &&
            active.deal.status !== 'lost' &&
            active.payment.currency === 'BRL' &&
            active.payment.referenceSource !== 'proposal'
          "
          xs
          ghost
          :label="t('PIX.FORM.CREATE_TITLE')"
          :is-loading="isLoadingReceiver"
          @click="openBilling(active, refresh)"
        />
      </div>
    </template>
    <template #chargeAction="{ charge }">
      <Button
        v-if="charge.status === 'pending' && !charge.overdue"
        xs
        ghost
        :label="t('COMMERCIAL_CONTEXT.DRAFT_PIX')"
        @click="draftPix(charge)"
      />
    </template>
    <template #default="{ selectDeal }">
      <form
        v-if="isCreateOpen"
        class="flex min-w-0 flex-col gap-2 border-t border-n-weak pt-2"
        @submit.prevent="createDeal(selectDeal)"
        @keydown.esc="isCreateOpen = false"
      >
        <label class="flex flex-col gap-1 text-xs text-n-slate-11">
          {{ t('CONVERSATION_DEALS.NAME') }}
          <input
            v-model="draftName"
            type="text"
            class="mb-0 min-w-0 rounded-md border border-n-weak bg-n-alpha-1 text-sm text-n-slate-12"
          />
        </label>
        <label class="flex flex-col gap-1 text-xs text-n-slate-11">
          {{ t('CONVERSATION_DEALS.VALUE') }}
          <input
            v-model="draftValue"
            type="number"
            min="0"
            step="0.01"
            inputmode="decimal"
            class="mb-0 min-w-0 rounded-md border border-n-weak bg-n-alpha-1 text-sm text-n-slate-12"
          />
        </label>
        <div class="flex flex-wrap gap-2">
          <Button
            type="submit"
            xs
            :is-loading="isCreating"
            :label="t('CONVERSATION_DEALS.CREATE_CONFIRM')"
          />
          <Button
            type="button"
            xs
            ghost
            slate
            :label="t('CONVERSATION_DEALS.PIX_CANCEL')"
            @click="isCreateOpen = false"
          />
        </div>
      </form>
      <Button
        v-else
        xs
        faded
        icon="i-lucide-plus"
        :label="t('CONVERSATION_DEALS.CREATE')"
        :is-loading="isPreparing"
        class="self-start"
        @click="openCreate"
      />
    </template>
  </ContactCommercialContext>
  <PixChargeFormDialog
    ref="pixDialog"
    :receiver="receiver"
    :is-submitting="isBilling"
    @submit="createCharge"
  />
</template>
