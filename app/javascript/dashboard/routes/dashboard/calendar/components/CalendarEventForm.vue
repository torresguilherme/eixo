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
import CrmDealsAPI from 'dashboard/api/crm/deals';
import {
  CALENDAR_EVENT_KINDS,
  CALENDAR_EVENT_STATUSES,
  CALENDAR_REMINDER_OPTIONS,
  fromDateTimeInput,
  toDateTimeInput,
} from 'dashboard/helper/calendar/constants';

const props = defineProps({
  event: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { reveal, touch, attempt, reset } = useRevealErrors();

const form = reactive({
  title: '',
  kind: 'meeting',
  status: 'scheduled',
  location: '',
  description: '',
  startsAt: '',
  endsAt: '',
  contactId: '',
  dealId: '',
  assignedToId: '',
  reminderMinutesBefore: '',
});

const contactOptions = ref([]);
const dealOptions = ref([]);
const agentOptions = ref([]);
const contactLabel = ref('');
const dealLabel = ref('');
const agentLabel = ref('');
const isLoadingContacts = ref(false);
const isLoadingDeals = ref(false);
const isLoadingAgents = ref(false);

const kindOptions = computed(() =>
  CALENDAR_EVENT_KINDS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const statusOptions = computed(() =>
  CALENDAR_EVENT_STATUSES.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const reminderOptions = computed(() =>
  CALENDAR_REMINDER_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const titleError = computed(() =>
  form.title.trim() ? '' : t('CALENDAR.EVENTS.FORM.REQUIRED_TITLE')
);

const startsAtError = computed(() =>
  form.startsAt ? '' : t('CALENDAR.EVENTS.FORM.REQUIRED_STARTS_AT')
);

// Same rule as the server (ends_at must be after starts_at), shown under the
// field instead of a toast. datetime-local values compare as plain strings.
const endsAtError = computed(() =>
  form.startsAt && form.endsAt && form.endsAt <= form.startsAt
    ? t('CALENDAR.EVENTS.FORM.ENDS_BEFORE_START')
    : ''
);

const toContactOption = contact => ({
  value: contact.id,
  label: contact.email ? `${contact.name} (${contact.email})` : contact.name,
});

const toAgentOption = agent => ({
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

const searchDeals = async (query = '') => {
  isLoadingDeals.value = true;
  try {
    const { data } = await CrmDealsAPI.get({ q: query, page: 1 });
    dealOptions.value = (data.payload || []).map(deal => ({
      value: deal.id,
      label: deal.name,
    }));
  } catch {
    dealOptions.value = [];
  } finally {
    isLoadingDeals.value = false;
  }
};

const searchAgents = async () => {
  isLoadingAgents.value = true;
  try {
    const { data } = await AgentsAPI.get();
    agentOptions.value = (data.payload || data || []).map(toAgentOption);
  } catch {
    agentOptions.value = [];
  } finally {
    isLoadingAgents.value = false;
  }
};

const handleContactChange = value => {
  form.contactId = value;
  const option = contactOptions.value.find(item => item.value === value);
  contactLabel.value = option?.label || contactLabel.value;
};

const handleDealChange = value => {
  form.dealId = value;
  const option = dealOptions.value.find(item => item.value === value);
  dealLabel.value = option?.label || dealLabel.value;
};

const handleAgentChange = value => {
  form.assignedToId = value;
  const option = agentOptions.value.find(item => item.value === value);
  agentLabel.value = option?.label || agentLabel.value;
};

const resetForm = () => {
  reset();
  const event = props.event || {};
  form.title = event.title || '';
  form.kind = event.kind || 'meeting';
  form.status = event.status || 'scheduled';
  form.location = event.location || '';
  form.description = event.description || '';
  form.startsAt = toDateTimeInput(event.startsAt);
  form.endsAt = toDateTimeInput(event.endsAt);
  form.contactId = event.contactId ?? '';
  form.dealId = event.dealId ?? '';
  form.assignedToId = event.assignedToId ?? '';
  form.reminderMinutesBefore =
    event.reminderMinutesBefore != null
      ? String(event.reminderMinutesBefore)
      : '';

  contactLabel.value = event.contact?.name || '';
  dealLabel.value = event.deal?.name || '';
  agentLabel.value =
    event.assignedTo?.name || event.assignedTo?.availableName || '';
};

watch(() => props.event, resetForm, { immediate: true });

onMounted(() => {
  searchAgents();
});

const buildPayload = () => ({
  title: form.title,
  kind: form.kind,
  status: form.status,
  location: form.location || null,
  description: form.description || null,
  starts_at: fromDateTimeInput(form.startsAt),
  ends_at: fromDateTimeInput(form.endsAt),
  contact_id: form.contactId || null,
  deal_id: form.dealId || null,
  assigned_to_id: form.assignedToId || null,
  reminder_minutes_before:
    form.reminderMinutesBefore === ''
      ? null
      : Number(form.reminderMinutesBefore),
});

const handleSubmit = () => {
  attempt();
  if (titleError.value || startsAtError.value || endsAtError.value) return;
  emit('submit', { payload: buildPayload(), id: props.event?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.title"
      :label="t('CALENDAR.EVENTS.FORM.TITLE')"
      :message="reveal('title', titleError)"
      :message-type="reveal('title', titleError) ? 'error' : 'info'"
      autofocus
      @blur="touch('title')"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CALENDAR.EVENTS.FORM.KIND') }}
        </span>
        <Select
          v-model="form.kind"
          :options="kindOptions"
          :aria-label="t('CALENDAR.EVENTS.FORM.KIND')"
          class="w-full"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CALENDAR.EVENTS.FORM.STATUS') }}
        </span>
        <Select
          v-model="form.status"
          :options="statusOptions"
          :aria-label="t('CALENDAR.EVENTS.FORM.STATUS')"
          class="w-full"
        />
      </label>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.startsAt"
        type="datetime-local"
        :label="t('CALENDAR.EVENTS.FORM.STARTS_AT')"
        :message="reveal('startsAt', startsAtError)"
        :message-type="reveal('startsAt', startsAtError) ? 'error' : 'info'"
        @blur="touch('startsAt')"
      />
      <Input
        v-model="form.endsAt"
        type="datetime-local"
        :label="t('CALENDAR.EVENTS.FORM.ENDS_AT')"
        :message="reveal('endsAt', endsAtError)"
        :message-type="reveal('endsAt', endsAtError) ? 'error' : 'info'"
        @blur="touch('endsAt')"
      />
    </div>

    <label class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CALENDAR.EVENTS.FORM.REMINDER') }}
      </span>
      <Select
        v-model="form.reminderMinutesBefore"
        :options="reminderOptions"
        :aria-label="t('CALENDAR.EVENTS.FORM.REMINDER')"
        class="w-full"
      />
      <p class="mb-0 text-xs text-n-slate-11">
        {{ t('CALENDAR.EVENTS.FORM.REMINDER_HELP') }}
      </p>
    </label>

    <Input
      v-model="form.location"
      :label="t('CALENDAR.EVENTS.FORM.LOCATION')"
    />

    <TextArea
      v-model="form.description"
      :label="t('CALENDAR.EVENTS.FORM.DESCRIPTION')"
      :max-length="5000"
      show-character-count
      auto-height
      resize
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CALENDAR.EVENTS.FORM.CONTACT') }}
        </span>
        <ComboBox
          :model-value="form.contactId"
          :options="contactOptions"
          :display-label="contactLabel || String(form.contactId || '')"
          :placeholder="t('CALENDAR.EVENTS.FORM.CONTACT')"
          :loading="isLoadingContacts"
          use-api-results
          @open="searchContacts('')"
          @search="searchContacts"
          @update:model-value="handleContactChange"
        />
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CALENDAR.EVENTS.FORM.DEAL') }}
        </span>
        <ComboBox
          :model-value="form.dealId"
          :options="dealOptions"
          :display-label="dealLabel || String(form.dealId || '')"
          :placeholder="t('CALENDAR.EVENTS.FORM.DEAL')"
          :loading="isLoadingDeals"
          use-api-results
          @open="searchDeals('')"
          @search="searchDeals"
          @update:model-value="handleDealChange"
        />
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CALENDAR.EVENTS.FORM.ASSIGNED_TO') }}
        </span>
        <ComboBox
          :model-value="form.assignedToId"
          :options="agentOptions"
          :display-label="agentLabel || String(form.assignedToId || '')"
          :placeholder="t('CALENDAR.EVENTS.FORM.ASSIGNED_TO')"
          :loading="isLoadingAgents"
          use-api-results
          @open="searchAgents"
          @update:model-value="handleAgentChange"
        />
      </div>
    </div>

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('CALENDAR.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('CALENDAR.COMMON.SAVE')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
