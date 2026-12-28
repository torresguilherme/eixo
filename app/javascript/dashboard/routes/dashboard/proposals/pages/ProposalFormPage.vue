<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import camelcaseKeys from 'camelcase-keys';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useMissingRecord } from 'dashboard/composables/useMissingRecord';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import { useProposalsStore } from 'dashboard/stores/proposals/proposals';
import { useProposalTemplatesStore } from 'dashboard/stores/proposals/templates';

import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ProposalForm from '../components/ProposalForm.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountId, accountScopedRoute } = useAccount();

const proposalsStore = useProposalsStore();
const templatesStore = useProposalTemplatesStore();

const proposalId = computed(() => route.params.proposalId);
const isEdit = computed(() => Boolean(proposalId.value));
const linkedDealId = computed(() =>
  !isEdit.value &&
  typeof route.query.dealId === 'string' &&
  /^\d+$/.test(route.query.dealId)
    ? route.query.dealId
    : null
);
const dealDefaults = ref(null);
const { run: runDealRequest, isPending: isLoadingDeal } = useAbortableRequest();

const proposal = computed(() =>
  isEdit.value
    ? proposalsStore.getProposalById(proposalId.value)
    : dealDefaults.value
);
const templates = computed(() => templatesStore.getTemplates);
const uiFlags = computed(() => proposalsStore.getUIFlags);
const isLoading = computed(
  () =>
    isLoadingDeal.value ||
    (isEdit.value && uiFlags.value.fetchingItem && !proposal.value)
);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const { leaveMissingRecord } = useMissingRecord();
const goToList = () =>
  router.push(
    dealDefaults.value
      ? accountScopedRoute(
          'crm_deal_detail_index',
          { dealId: dealDefaults.value.dealId },
          { tab: 'commercial' }
        )
      : accountScopedRoute('proposals_index')
  );

watch(
  [linkedDealId, accountId],
  async ([id]) => {
    dealDefaults.value = null;
    if (!id) return;
    try {
      const response = await runDealRequest(signal =>
        CrmDealsAPI.show(id, { signal })
      );
      if (!response || linkedDealId.value !== id) return;
      const deal = camelcaseKeys(response.data.payload, { deep: true });
      // The deal name is a good first title ("Banheiro suíte — Rafael");
      // it stays editable.
      dealDefaults.value = {
        title: deal.name,
        currency: deal.currency,
        contactId: deal.contactId,
        contact: deal.contact,
        dealId: deal.id,
        deal: { name: deal.name },
      };
    } catch {
      useAlert(t('PROPOSALS.FORM.DEAL_LOAD_ERROR'));
    }
  },
  { immediate: true }
);

const loadTemplates = async () => {
  try {
    await templatesStore.get({ kind: 'proposal', active: true });
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.COMMON.GENERIC_ERROR'));
  }
};

const loadProposal = async () => {
  try {
    const record = await proposalsStore.getById(proposalId.value);
    if (record.status !== 'draft') {
      await router.replace(
        accountScopedRoute(
          'proposal_detail_index',
          { proposalId: record.id },
          { conversationId: route.query.conversationId }
        )
      );
    }
  } catch (error) {
    if (proposal.value) {
      useAlert(error.message || t('PROPOSALS.DETAIL.LOAD_ERROR'));
      return;
    }
    leaveMissingRecord({ name: 'proposals_index' });
  }
};

const handleSubmit = async ({ payload, isEdit: editing }) => {
  try {
    let saved;
    if (editing) {
      saved = await proposalsStore.update(proposalId.value, {
        proposal: payload,
      });
    } else {
      saved = await proposalsStore.create({ proposal: payload });
    }
    useAlert(
      editing
        ? t('PROPOSALS.FORM.UPDATE_SUCCESS')
        : t('PROPOSALS.FORM.CREATE_SUCCESS')
    );
    router.push(
      accountScopedRoute(
        'proposal_detail_index',
        { proposalId: saved.id },
        { conversationId: route.query.conversationId }
      )
    );
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.FORM.SAVE_ERROR'));
  }
};

onMounted(async () => {
  await loadTemplates();
  if (isEdit.value) await loadProposal();
});
</script>

<template>
  <ModulePageLayout
    :title="
      isEdit ? t('PROPOSALS.FORM.EDIT_TITLE') : t('PROPOSALS.FORM.CREATE_TITLE')
    "
  >
    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <div v-else class="w-full max-w-3xl p-6 mx-auto">
      <ProposalForm
        :proposal="proposal"
        :templates="templates"
        :is-submitting="isSubmitting"
        @submit="handleSubmit"
        @cancel="goToList"
      />
    </div>
  </ModulePageLayout>
</template>
