<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import Button from 'dashboard/components-next/button/Button.vue';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import AgentsAPI from 'dashboard/api/agents';
import ContactAPI from 'dashboard/api/contacts';
import {
  CONSULTATION_STATUS_OPTIONS,
  fromDateTimeInput,
  toDateTimeInput,
} from 'dashboard/helper/consultations/constants';

const props = defineProps({
  consultation: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { reveal, touch, attempt, reset } = useRevealErrors();

const form = reactive({
  contactId: '',
  professionalId: '',
  status: 'scheduled',
  scheduledAt: '',
  notes: '',
});

const contactOptions = ref([]);
const professionalOptions = ref([]);
const contactLabel = ref('');
const professionalLabel = ref('');
const isLoadingContacts = ref(false);
const isLoadingProfessionals = ref(false);

const statusOptions = computed(() =>
  CONSULTATION_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const contactError = computed(() =>
  form.contactId ? '' : t('CONSULTATIONS.FORM.REQUIRED_CONTACT')
);

const scheduledAtError = computed(() =>
  form.scheduledAt ? '' : t('CONSULTATIONS.FORM.REQUIRED_SCHEDULED_AT')
);

const toContactOption = contact => ({
  value: contact.id,
  label: contact.email ? `${contact.name} (${contact.email})` : contact.name,
});

const toProfessionalOption = agent => ({
  value: agent.id,
  label: agent.name || agent.available_name || agent.email,
});

const searchContacts = async (query = '') => {
  isLoadingContacts.value = true;
  try {
    const { data } = await ContactAPI.search(query, 1, 'name');
    contactOptions.value = (data.payload || []).map(toContactOption);
  } catch {
    contactOptions.value = [];
  } finally {
    isLoadingContacts.value = false;
  }
};

const searchProfessionals = async () => {
  isLoadingProfessionals.value = true;
  try {
    const { data } = await AgentsAPI.get();
    professionalOptions.value = (data.payload || data || []).map(
      toProfessionalOption
    );
  } catch {
    professionalOptions.value = [];
  } finally {
    isLoadingProfessionals.value = false;
  }
};

const handleContactChange = value => {
  form.contactId = value;
  const option = contactOptions.value.find(item => item.value === value);
  contactLabel.value = option?.label || contactLabel.value;
};

const handleProfessionalChange = value => {
  form.professionalId = value;
  const option = professionalOptions.value.find(item => item.value === value);
  professionalLabel.value = option?.label || professionalLabel.value;
};

const resetForm = () => {
  reset();
  const consultation = props.consultation || {};
  form.contactId = consultation.contactId ?? '';
  form.professionalId = consultation.professionalId ?? '';
  form.status = consultation.status || 'scheduled';
  form.scheduledAt = toDateTimeInput(consultation.scheduledAt);
  form.notes = consultation.notes || '';

  contactLabel.value = consultation.contact?.name || '';
  professionalLabel.value =
    consultation.professional?.name ||
    consultation.professional?.availableName ||
    '';
};

watch(() => props.consultation, resetForm, { immediate: true });

onMounted(() => {
  searchProfessionals();
});

const buildPayload = () => ({
  contact_id: form.contactId || null,
  professional_id: form.professionalId || null,
  status: form.status,
  scheduled_at: fromDateTimeInput(form.scheduledAt),
  notes: form.notes || null,
});

const handleSubmit = () => {
  attempt();
  if (contactError.value || scheduledAtError.value) return;
  emit('submit', { payload: buildPayload(), id: props.consultation?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <div class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CONSULTATIONS.FORM.CONTACT') }}
      </span>
      <ComboBox
        :model-value="form.contactId"
        :options="contactOptions"
        :display-label="contactLabel || String(form.contactId || '')"
        :placeholder="t('CONSULTATIONS.FORM.CONTACT')"
        :loading="isLoadingContacts"
        use-api-results
        @open="searchContacts('')"
        @search="searchContacts"
        @update:model-value="handleContactChange"
      />
      <span
        v-if="reveal('contact', contactError)"
        class="text-xs text-n-ruby-11"
      >
        {{ contactError }}
      </span>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.scheduledAt"
        type="datetime-local"
        :label="t('CONSULTATIONS.FORM.SCHEDULED_AT')"
        :message="reveal('scheduledAt', scheduledAtError)"
        :message-type="
          reveal('scheduledAt', scheduledAtError) ? 'error' : 'info'
        "
        @blur="touch('scheduledAt')"
      />
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CONSULTATIONS.FORM.STATUS') }}
        </span>
        <Select
          v-model="form.status"
          :options="statusOptions"
          :aria-label="t('CONSULTATIONS.FORM.STATUS')"
          class="w-full"
        />
      </label>
    </div>

    <div class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CONSULTATIONS.FORM.PROFESSIONAL') }}
      </span>
      <ComboBox
        :model-value="form.professionalId"
        :options="professionalOptions"
        :display-label="professionalLabel || String(form.professionalId || '')"
        :placeholder="t('CONSULTATIONS.FORM.PROFESSIONAL')"
        :loading="isLoadingProfessionals"
        use-api-results
        @open="searchProfessionals"
        @update:model-value="handleProfessionalChange"
      />
    </div>

    <TextArea
      v-model="form.notes"
      :label="t('CONSULTATIONS.FORM.NOTES')"
      :max-length="5000"
      show-character-count
      auto-height
      resize
    />

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('CONSULTATIONS.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('CONSULTATIONS.COMMON.SAVE')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
