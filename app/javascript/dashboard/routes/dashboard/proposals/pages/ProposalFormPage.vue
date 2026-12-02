<script setup>
import { computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useProposalsStore } from 'dashboard/stores/proposals/proposals';
import { useProposalTemplatesStore } from 'dashboard/stores/proposals/templates';

import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

import ProposalPageLayout from '../components/ProposalPageLayout.vue';
import ProposalForm from '../components/ProposalForm.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();

const proposalsStore = useProposalsStore();
const templatesStore = useProposalTemplatesStore();

const proposalId = computed(() => route.params.proposalId);
const isEdit = computed(() => Boolean(proposalId.value));

const proposal = computed(() =>
  isEdit.value ? proposalsStore.getProposalById(proposalId.value) : null
);
const templates = computed(() => templatesStore.getTemplates);
const uiFlags = computed(() => proposalsStore.getUIFlags);
const isLoading = computed(
  () => isEdit.value && uiFlags.value.fetchingItem && !proposal.value
);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const goToList = () =>
  router.push(accountScopedRoute('proposals_index'));

const loadTemplates = async () => {
  try {
    await templatesStore.get({ kind: 'proposal', active: true });
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.COMMON.GENERIC_ERROR'));
  }
};

const loadProposal = async () => {
  try {
    await proposalsStore.getById(proposalId.value);
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.DETAIL.LOAD_ERROR'));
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
      accountScopedRoute('proposal_detail_index', { proposalId: saved.id })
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
  <ProposalPageLayout
    :overline="t('PROPOSALS.NAV.TITLE')"
    :title="
      isEdit
        ? t('PROPOSALS.FORM.EDIT_TITLE')
        : t('PROPOSALS.FORM.CREATE_TITLE')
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
  </ProposalPageLayout>
</template>
