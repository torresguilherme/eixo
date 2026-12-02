<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useProposalTemplatesStore } from 'dashboard/stores/proposals/templates';
import { TEMPLATE_KIND_OPTIONS } from 'dashboard/helper/proposals/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import ProposalPageLayout from '../components/ProposalPageLayout.vue';
import TemplateFormDialog from '../components/TemplateFormDialog.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const templatesStore = useProposalTemplatesStore();

const formRef = ref(null);
const filters = reactive({ kind: '' });

const templates = computed(() => templatesStore.getTemplates);
const uiFlags = computed(() => templatesStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !templates.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const kindOptions = computed(() => [
  { value: '', label: t('PROPOSALS.TEMPLATES.KIND_ALL') },
  ...TEMPLATE_KIND_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const kindLabel = kind => {
  const option = TEMPLATE_KIND_OPTIONS.find(item => item.value === kind);
  return option ? t(option.labelKey) : kind || '—';
};

const fetchTemplates = async () => {
  try {
    await templatesStore.get({ kind: filters.kind || undefined });
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.COMMON.GENERIC_ERROR'));
  }
};

const handleCreate = () => formRef.value?.open();
const handleEdit = template => formRef.value?.open({ template });

// The API expects a snake_case body nested under `proposal_template`.
const buildTemplatePayload = form => ({
  proposal_template: {
    name: form.name,
    kind: form.kind,
    body: form.body || null,
    active: Boolean(form.active),
    position:
      form.position === '' || form.position === null
        ? null
        : Number(form.position),
  },
});

const handleSubmit = async form => {
  try {
    const payload = buildTemplatePayload(form);
    if (form.id) {
      await templatesStore.update(form.id, payload);
      useAlert(t('PROPOSALS.TEMPLATES.UPDATE_SUCCESS'));
    } else {
      await templatesStore.create(payload);
      useAlert(t('PROPOSALS.TEMPLATES.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    fetchTemplates();
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.TEMPLATES.SAVE_ERROR'));
  }
};

const handleDelete = async template => {
  try {
    await templatesStore.delete(template.id);
    useAlert(t('PROPOSALS.TEMPLATES.DELETE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.TEMPLATES.DELETE_ERROR'));
  }
};

watch(() => filters.kind, fetchTemplates);

onMounted(fetchTemplates);
</script>

<template>
  <ProposalPageLayout
    :overline="t('PROPOSALS.NAV.TITLE')"
    :title="t('PROPOSALS.TEMPLATES.TITLE')"
    :subtitle="t('PROPOSALS.TEMPLATES.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        color="blue"
        icon="i-lucide-plus"
        :label="t('PROPOSALS.TEMPLATES.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div class="px-6 py-4 border-b border-n-weak">
        <Select
          v-model="filters.kind"
          :options="kindOptions"
          :aria-label="t('PROPOSALS.TEMPLATES.FILTER_KIND')"
        />
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!templates.length"
        :title="t('PROPOSALS.TEMPLATES.EMPTY')"
        :subtitle="t('PROPOSALS.TEMPLATES.EMPTY_SUBTITLE')"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            v-if="isAdmin"
            color="blue"
            :label="t('PROPOSALS.TEMPLATES.NEW')"
            @click="handleCreate"
          />
        </template>
      </EmptyStateLayout>

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-6 py-3 font-medium text-start">
                {{ t('PROPOSALS.TEMPLATES.COLUMNS.NAME') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PROPOSALS.TEMPLATES.COLUMNS.KIND') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PROPOSALS.TEMPLATES.COLUMNS.ACTIVE') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-end md:table-cell">
                {{ t('PROPOSALS.TEMPLATES.COLUMNS.POSITION') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('PROPOSALS.TEMPLATES.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="template in templates" :key="template.id" class="group">
              <td class="px-6 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ template.name }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="text-n-slate-11">
                  {{ kindLabel(template.kind) }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <WootLabel
                  compact
                  :color="template.active ? 'teal' : 'slate'"
                  :label="
                    t(
                      template.active
                        ? 'PROPOSALS.COMMON.ACTIVE'
                        : 'PROPOSALS.COMMON.INACTIVE'
                    )
                  "
                />
              </td>
              <td
                class="hidden px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-11 md:table-cell"
              >
                {{ template.position ?? '—' }}
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div class="flex items-center justify-end gap-1">
                  <Button
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('PROPOSALS.COMMON.EDIT')"
                    @click="handleEdit(template)"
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
                    @click="handleDelete(template)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <TemplateFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </ProposalPageLayout>
</template>
