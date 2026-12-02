<script setup>
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import ContactAPI from 'dashboard/api/contacts';
import ProposalsAPI from 'dashboard/api/proposals/proposals';
import { DOCUMENT_KIND_OPTIONS } from 'dashboard/helper/proposals/constants';

const props = defineProps({
  document: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  name: '',
  kind: 'generated',
  content: '',
  proposalId: '',
  contactId: '',
  file: null,
});

const proposalOptions = ref([]);
const contactOptions = ref([]);
const isLoadingProposals = ref(false);
const isLoadingContacts = ref(false);

const nameError = computed(() =>
  form.name.trim() ? '' : t('PROPOSALS.DOCUMENTS.FORM.REQUIRED_NAME')
);

const kindOptions = computed(() =>
  DOCUMENT_KIND_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const fileName = computed(() => form.file?.name || '');

const toContactOption = contact => ({
  value: contact.id,
  label: contact.email ? `${contact.name} (${contact.email})` : contact.name,
});

const toProposalOption = proposal => ({
  value: proposal.id,
  label: proposal.number
    ? `${proposal.number} · ${proposal.title}`
    : proposal.title,
});

const searchProposals = async (query = '') => {
  isLoadingProposals.value = true;
  try {
    const { data } = await ProposalsAPI.get({ q: query, page: 1 });
    proposalOptions.value = (data.payload || []).map(toProposalOption);
  } catch {
    // The picker is optional; a failed lookup just shows an empty list.
    proposalOptions.value = [];
  } finally {
    isLoadingProposals.value = false;
  }
};

const searchContacts = async (query = '') => {
  isLoadingContacts.value = true;
  try {
    const { data } = await ContactAPI.search(query, 1, 'name');
    contactOptions.value = (data.payload || []).map(toContactOption);
  } catch {
    // The picker is optional; a failed lookup just shows an empty list.
    contactOptions.value = [];
  } finally {
    isLoadingContacts.value = false;
  }
};

const resetForm = () => {
  const document = props.document || {};
  form.name = document.name || '';
  form.kind = document.kind || 'generated';
  form.content = document.content || '';
  form.proposalId = document.proposalId ?? '';
  form.contactId = document.contactId ?? '';
  form.file = null;
};

watch(() => props.document, resetForm, { immediate: true });

const handleFileChange = event => {
  form.file = event.target.files?.[0] || null;
};

const clearFile = () => {
  form.file = null;
};

const handleSubmit = () => {
  if (nameError.value) return;
  emit('submit', { ...form, id: props.document?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('PROPOSALS.DOCUMENTS.FORM.NAME')"
      :message="nameError"
      :message-type="nameError ? 'error' : 'info'"
      autofocus
    />

    <label class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('PROPOSALS.DOCUMENTS.FORM.KIND') }}
      </span>
      <Select
        v-model="form.kind"
        :options="kindOptions"
        :aria-label="t('PROPOSALS.DOCUMENTS.FORM.KIND')"
        class="w-full"
      />
    </label>

    <TextArea
      v-model="form.content"
      :label="t('PROPOSALS.DOCUMENTS.FORM.CONTENT')"
      :max-length="10000"
      show-character-count
      auto-height
      resize
    />

    <div class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('PROPOSALS.DOCUMENTS.FORM.FILE') }}
      </span>
      <div class="flex items-center gap-2">
        <input
          type="file"
          class="block w-full text-sm reset-base text-n-slate-11 file:me-3 file:rounded-lg file:border-0 file:bg-n-alpha-black2 file:px-3 file:py-2 file:text-sm file:font-medium file:text-n-slate-12"
          :aria-label="t('PROPOSALS.DOCUMENTS.FORM.FILE')"
          @change="handleFileChange"
        />
        <Button
          v-if="fileName"
          type="button"
          variant="ghost"
          color="slate"
          size="xs"
          icon="i-lucide-x"
          :aria-label="t('PROPOSALS.DOCUMENTS.FORM.CLEAR_FILE')"
          @click="clearFile"
        />
      </div>
      <p class="mb-0 text-xs text-n-slate-11">
        {{ t('PROPOSALS.DOCUMENTS.FORM.FILE_HELP') }}
      </p>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.DOCUMENTS.FORM.PROPOSAL') }}
        </span>
        <ComboBox
          v-model="form.proposalId"
          :options="proposalOptions"
          :placeholder="t('PROPOSALS.DOCUMENTS.FORM.PROPOSAL')"
          :display-label="String(form.proposalId || '')"
          :loading="isLoadingProposals"
          use-api-results
          @open="searchProposals('')"
          @search="searchProposals"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.DOCUMENTS.FORM.CONTACT') }}
        </span>
        <ComboBox
          v-model="form.contactId"
          :options="contactOptions"
          :placeholder="t('PROPOSALS.DOCUMENTS.FORM.CONTACT')"
          :display-label="String(form.contactId || '')"
          :loading="isLoadingContacts"
          use-api-results
          @open="searchContacts('')"
          @search="searchContacts"
        />
      </label>
    </div>

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('PROPOSALS.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('PROPOSALS.COMMON.SAVE')"
        :is-loading="isSubmitting"
        :disabled="Boolean(nameError)"
      />
    </div>
  </form>
</template>
