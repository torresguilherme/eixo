<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useProposalDocumentsStore } from 'dashboard/stores/proposals/documents';
import {
  DOCUMENT_KIND_OPTIONS,
  formatProposalDateTime,
} from 'dashboard/helper/proposals/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import DocumentFormDialog from '../components/DocumentFormDialog.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const documentsStore = useProposalDocumentsStore();

const formRef = ref(null);
const filters = reactive({ kind: '' });

const documents = computed(() => documentsStore.getDocuments);
const uiFlags = computed(() => documentsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !documents.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const kindOptions = computed(() => [
  { value: '', label: t('PROPOSALS.DOCUMENTS.KIND_ALL') },
  ...DOCUMENT_KIND_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const kindLabel = kind => {
  const option = DOCUMENT_KIND_OPTIONS.find(item => item.value === kind);
  return option ? t(option.labelKey) : kind || '—';
};

const fetchDocuments = async () => {
  try {
    await documentsStore.get({ kind: filters.kind || undefined });
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.COMMON.GENERIC_ERROR'));
  }
};

const handleCreate = () => formRef.value?.open();
const handleEdit = document => formRef.value?.open({ document });

// The API wraps these attributes under `proposal_document` and switches to
// multipart/form-data when a file is present.
const buildDocumentPayload = form => {
  const payload = {
    name: form.name,
    kind: form.kind,
    content: form.content || null,
    proposal_id: form.proposalId || null,
    contact_id: form.contactId || null,
  };
  if (form.file) payload.file = form.file;
  return payload;
};

const handleSubmit = async form => {
  try {
    const payload = buildDocumentPayload(form);
    if (form.id) {
      await documentsStore.update(form.id, payload);
      useAlert(t('PROPOSALS.DOCUMENTS.UPDATE_SUCCESS'));
    } else {
      await documentsStore.create(payload);
      useAlert(t('PROPOSALS.DOCUMENTS.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    fetchDocuments();
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.DOCUMENTS.SAVE_ERROR'));
  }
};

const handleDelete = async document => {
  try {
    await documentsStore.delete(document.id);
    useAlert(t('PROPOSALS.DOCUMENTS.DELETE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.DOCUMENTS.DELETE_ERROR'));
  }
};

watch(() => filters.kind, fetchDocuments);

onMounted(fetchDocuments);
</script>

<template>
  <ModulePageLayout
    :title="t('PROPOSALS.DOCUMENTS.TITLE')"
    :subtitle="t('PROPOSALS.DOCUMENTS.SUBTITLE')"
  >
    <template #actions>
      <Button
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('PROPOSALS.DOCUMENTS.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div class="px-6 py-4 border-b border-n-weak">
        <Select
          v-model="filters.kind"
          size="sm"
          :options="kindOptions"
          :aria-label="t('PROPOSALS.DOCUMENTS.FILTER_KIND')"
        />
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!documents.length"
        :title="t('PROPOSALS.DOCUMENTS.EMPTY')"
        :subtitle="t('PROPOSALS.DOCUMENTS.EMPTY_SUBTITLE')"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            color="blue"
            :label="t('PROPOSALS.DOCUMENTS.NEW')"
            @click="handleCreate"
          />
        </template>
      </EmptyStateLayout>

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-6 py-3 font-medium text-start">
                {{ t('PROPOSALS.DOCUMENTS.COLUMNS.NAME') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PROPOSALS.DOCUMENTS.COLUMNS.KIND') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PROPOSALS.DOCUMENTS.COLUMNS.FILE') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-end md:table-cell">
                {{ t('PROPOSALS.DOCUMENTS.COLUMNS.PROPOSAL') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('PROPOSALS.DOCUMENTS.COLUMNS.CREATED_AT') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('PROPOSALS.DOCUMENTS.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="document in documents" :key="document.id" class="group">
              <td class="px-6 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ document.name }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="text-n-slate-11">
                  {{ kindLabel(document.kind) }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <a
                  v-if="document.fileUrl"
                  :href="document.fileUrl"
                  target="_blank"
                  rel="noopener noreferrer"
                  class="inline-flex items-center gap-1 text-n-blue-11 hover:underline"
                >
                  <span class="truncate max-w-[12rem]">
                    {{
                      document.fileFilename || t('PROPOSALS.DOCUMENTS.DOWNLOAD')
                    }}
                  </span>
                </a>
                <span v-else class="text-n-slate-10">
                  {{ t('PROPOSALS.DOCUMENTS.NO_FILE') }}
                </span>
              </td>
              <td
                class="hidden px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-11 md:table-cell"
              >
                {{ document.proposalId ? `#${document.proposalId}` : '—' }}
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ formatProposalDateTime(document.createdAt) }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div class="flex items-center justify-end gap-1">
                  <Button
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('PROPOSALS.COMMON.EDIT')"
                    @click="handleEdit(document)"
                  />
                  <ConfirmButton
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('PROPOSALS.COMMON.DELETE')"
                    @click="handleDelete(document)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <DocumentFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </ModulePageLayout>
</template>
