<script setup>
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import Button from 'dashboard/components-next/button/Button.vue';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import ContactAPI from 'dashboard/api/contacts';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import ProposalsAPI from 'dashboard/api/proposals/proposals';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { PIX_STATUS_OPTIONS } from 'dashboard/helper/pix/constants';

const props = defineProps({
  charge: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
  proposalBound: { type: Boolean, default: false },
  // The account-level receiver: members cannot change where money lands, only
  // administrators can (see the account Pix settings).
  receiver: { type: Object, default: () => ({}) },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { touch, reveal, attempt } = useRevealErrors();
const { isAdmin } = useAdmin();

const receiverConfigured = computed(() => Boolean(props.receiver?.configured));
const receiverLocation = computed(() =>
  [props.receiver?.receiverName, props.receiver?.receiverCity]
    .filter(Boolean)
    .join(' — ')
);

const form = reactive({
  description: '',
  amount: '',
  status: 'pending',
  pixKey: '',
  receiverName: '',
  receiverCity: '',
  txid: '',
  expiresAt: '',
  contactId: '',
  dealId: '',
  proposalId: '',
});

const contactOptions = ref([]);
const dealOptions = ref([]);
const proposalOptions = ref([]);
const contactLabel = ref('');
const dealLabel = ref('');
const proposalLabel = ref('');
const isLoadingContacts = ref(false);
const isLoadingDeals = ref(false);
const isLoadingProposals = ref(false);

const PIX_KEY_MAX_LENGTH = 255;
const RECEIVER_NAME_MAX_LENGTH = 25;
const RECEIVER_CITY_MAX_LENGTH = 15;
const TXID_MAX_LENGTH = 25;
// Mirrors PixCharge::TXID_FORMAT so invalid ids are rejected before the request.
const TXID_PATTERN = /^[A-Za-z0-9]{1,25}$/;

const isEdit = computed(() => Boolean(props.charge?.id));

const pixKeyError = computed(() => {
  if (!isAdmin.value) return '';
  const value = form.pixKey.trim();
  if (!value) return t('PIX.FORM.REQUIRED_PIX_KEY');
  if (value.length > PIX_KEY_MAX_LENGTH)
    return t('PIX.FORM.PIX_KEY_TOO_LONG', { max: PIX_KEY_MAX_LENGTH });
  return '';
});
const receiverNameError = computed(() => {
  if (!isAdmin.value) return '';
  const value = form.receiverName.trim();
  if (!value) return t('PIX.FORM.REQUIRED_RECEIVER');
  if (value.length > RECEIVER_NAME_MAX_LENGTH)
    return t('PIX.FORM.RECEIVER_NAME_TOO_LONG', {
      max: RECEIVER_NAME_MAX_LENGTH,
    });
  return '';
});
const receiverCityError = computed(() => {
  if (!isAdmin.value) return '';
  const value = form.receiverCity.trim();
  if (!value) return t('PIX.FORM.REQUIRED_RECEIVER_CITY');
  if (value.length > RECEIVER_CITY_MAX_LENGTH)
    return t('PIX.FORM.RECEIVER_CITY_TOO_LONG', {
      max: RECEIVER_CITY_MAX_LENGTH,
    });
  return '';
});
const amountError = computed(() => {
  if (form.amount === '' || form.amount === null || form.amount === undefined)
    return t('PIX.FORM.REQUIRED_AMOUNT');
  return Number(form.amount) > 0 ? '' : t('PIX.FORM.INVALID_AMOUNT');
});
const txidError = computed(() => {
  const value = form.txid.trim();
  return value && !TXID_PATTERN.test(value)
    ? t('PIX.FORM.INVALID_TXID', { max: TXID_MAX_LENGTH })
    : '';
});

// A member can only create charges against the account receiver, so a missing
// receiver blocks submission until an administrator configures it.
const receiverMissingError = computed(() =>
  !isAdmin.value && !receiverConfigured.value
    ? t('PIX.FORM.RECEIVER_NOT_CONFIGURED')
    : ''
);

const hasValidationError = computed(() =>
  Boolean(
    amountError.value ||
      pixKeyError.value ||
      receiverNameError.value ||
      receiverCityError.value ||
      txidError.value ||
      receiverMissingError.value
  )
);

const statusOptions = computed(() =>
  PIX_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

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

const searchProposals = async (query = '') => {
  isLoadingProposals.value = true;
  try {
    const { data } = await ProposalsAPI.get({ q: query, page: 1 });
    proposalOptions.value = (data.payload || []).map(toProposalOption);
  } catch {
    proposalOptions.value = [];
  } finally {
    isLoadingProposals.value = false;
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

const handleProposalChange = value => {
  form.proposalId = value;
  const option = proposalOptions.value.find(item => item.value === value);
  proposalLabel.value = option?.label || proposalLabel.value;
};

const pad = value => String(value).padStart(2, '0');

const toDateTimeLocal = unixSeconds => {
  if (!unixSeconds) return '';
  const date = new Date(Number(unixSeconds) * 1000);
  if (Number.isNaN(date.getTime())) return '';
  const day = `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
  const time = `${pad(date.getHours())}:${pad(date.getMinutes())}`;
  return `${day}T${time}`;
};

const resetForm = () => {
  const charge = props.charge || {};
  form.description = charge.description || '';
  form.amount = charge.amount ?? '';
  form.status = charge.status || 'pending';
  // A new charge starts from the account's saved receiver, so the second
  // charge does not ask for the key, name and city again.
  const receiver = charge.id ? {} : props.receiver || {};
  form.pixKey = charge.pixKey || receiver.pixKey || '';
  form.receiverName = charge.receiverName || receiver.receiverName || '';
  form.receiverCity = charge.receiverCity || receiver.receiverCity || '';
  form.txid = charge.txid || '';
  form.expiresAt = toDateTimeLocal(charge.expiresAt);
  form.contactId = charge.contactId ?? '';
  form.dealId = charge.dealId ?? '';
  form.proposalId = charge.proposalId ?? '';

  contactLabel.value = charge.contact?.name || '';
  dealLabel.value = charge.deal?.name || '';
  proposalLabel.value = charge.proposal?.title || '';
};

watch(() => props.charge, resetForm, { immediate: true });

// The receiver loads with the page and may arrive after the form opens: fill
// only the fields still empty, never over what the user typed.
watch(
  () => props.receiver,
  receiver => {
    if (isEdit.value || !receiver) return;
    if (!form.pixKey) form.pixKey = receiver.pixKey || '';
    if (!form.receiverName) form.receiverName = receiver.receiverName || '';
    if (!form.receiverCity) form.receiverCity = receiver.receiverCity || '';
  }
);

const toNumber = (value, fallback = 0) => {
  if (value === '' || value === null || value === undefined) return fallback;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? fallback : parsed;
};

const buildPayload = () => {
  const payload = {
    description: form.description || null,
    amount: toNumber(form.amount, 0),
    txid: form.txid || null,
    // `datetime-local` yields a local wall-clock string; convert it to an ISO
    // instant so the server stores the moment the user picked, not UTC.
    expires_at: form.expiresAt ? new Date(form.expiresAt).toISOString() : null,
    contact_id: form.contactId || null,
    deal_id: form.dealId || null,
    proposal_id: form.proposalId || null,
  };
  // Only administrators choose the payment destination and the status; a
  // member's charge inherits the account receiver and stays pending.
  if (isAdmin.value) {
    if (!props.proposalBound) payload.status = form.status;
    payload.pix_key = form.pixKey;
    payload.receiver_name = form.receiverName;
    payload.receiver_city = form.receiverCity;
  }
  return payload;
};

// First charge on an account without a receiver: offer to keep this key,
// name and city as the default, so the next charge starts filled in.
const canSaveAsReceiver = computed(
  () => isAdmin.value && !receiverConfigured.value && !isEdit.value
);
const saveAsReceiver = ref(true);

const handleSubmit = () => {
  attempt();
  if (hasValidationError.value) return;
  emit('submit', {
    payload: buildPayload(),
    isEdit: isEdit.value,
    receiver:
      canSaveAsReceiver.value && saveAsReceiver.value
        ? {
            pix_key: form.pixKey,
            receiver_name: form.receiverName,
            receiver_city: form.receiverCity,
          }
        : null,
  });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <TextArea
      v-model="form.description"
      :label="t('PIX.FORM.DESCRIPTION')"
      :max-length="255"
      show-character-count
      auto-height
      resize
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.amount"
        type="number"
        min="0"
        :label="t('PIX.FORM.AMOUNT')"
        :message="reveal('amount', amountError)"
        :message-type="reveal('amount', amountError) ? 'error' : 'info'"
        @blur="touch('amount')"
      />
      <label v-if="isAdmin && !proposalBound" class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PIX.FORM.STATUS') }}
        </span>
        <Select
          v-model="form.status"
          :options="statusOptions"
          :aria-label="t('PIX.FORM.STATUS')"
          class="w-full"
        />
      </label>
    </div>

    <div
      v-if="!isAdmin"
      class="flex flex-col gap-1 p-3 text-sm border rounded-lg border-n-weak bg-n-alpha-black2"
    >
      <span class="font-medium text-n-slate-12">
        {{ t('PIX.FORM.RECEIVER_LOCKED_TITLE') }}
      </span>
      <template v-if="receiverConfigured">
        <span class="text-n-slate-11">{{ receiverLocation }}</span>
        <span class="text-n-slate-11">{{ receiver.pixKey }}</span>
      </template>
      <span v-else class="text-n-ruby-11">
        {{ t('PIX.FORM.RECEIVER_NOT_CONFIGURED') }}
      </span>
    </div>

    <Input
      v-if="isAdmin"
      v-model="form.pixKey"
      :label="t('PIX.FORM.PIX_KEY')"
      :message="reveal('pixKey', pixKeyError)"
      :message-type="reveal('pixKey', pixKeyError) ? 'error' : 'info'"
      @blur="touch('pixKey')"
    />

    <div v-if="isAdmin" class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.receiverName"
        :label="t('PIX.FORM.RECEIVER_NAME')"
        :message="reveal('receiverName', receiverNameError)"
        :message-type="
          reveal('receiverName', receiverNameError) ? 'error' : 'info'
        "
        @blur="touch('receiverName')"
      />
      <Input
        v-model="form.receiverCity"
        :label="t('PIX.FORM.RECEIVER_CITY')"
        :message="reveal('receiverCity', receiverCityError)"
        :message-type="
          reveal('receiverCity', receiverCityError) ? 'error' : 'info'
        "
        @blur="touch('receiverCity')"
      />
    </div>

    <label
      v-if="canSaveAsReceiver"
      class="flex items-center gap-2 text-sm cursor-pointer text-n-slate-12"
    >
      <input
        v-model="saveAsReceiver"
        type="checkbox"
        class="m-0 size-4 accent-n-brand"
      />
      {{ t('PIX.FORM.SAVE_AS_RECEIVER') }}
    </label>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.txid"
        :label="t('PIX.FORM.TXID')"
        :message="reveal('txid', txidError) || t('PIX.FORM.TXID_HELP')"
        :message-type="reveal('txid', txidError) ? 'error' : 'info'"
        @blur="touch('txid')"
      />
      <Input
        v-model="form.expiresAt"
        type="datetime-local"
        :label="t('PIX.FORM.EXPIRES_AT')"
      />
    </div>

    <div v-if="!proposalBound" class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PIX.FORM.CONTACT') }}
        </span>
        <ComboBox
          :model-value="form.contactId"
          :options="contactOptions"
          :display-label="contactLabel || String(form.contactId || '')"
          :placeholder="t('PIX.FORM.CONTACT')"
          :loading="isLoadingContacts"
          use-api-results
          @open="searchContacts('')"
          @search="searchContacts"
          @update:model-value="handleContactChange"
        />
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PIX.FORM.DEAL') }}
        </span>
        <ComboBox
          :model-value="form.dealId"
          :options="dealOptions"
          :display-label="dealLabel || String(form.dealId || '')"
          :placeholder="t('PIX.FORM.DEAL')"
          :loading="isLoadingDeals"
          use-api-results
          @open="searchDeals('')"
          @search="searchDeals"
          @update:model-value="handleDealChange"
        />
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PIX.FORM.PROPOSAL') }}
        </span>
        <ComboBox
          :model-value="form.proposalId"
          :options="proposalOptions"
          :display-label="proposalLabel || String(form.proposalId || '')"
          :placeholder="t('PIX.FORM.PROPOSAL')"
          :loading="isLoadingProposals"
          use-api-results
          @open="searchProposals('')"
          @search="searchProposals"
          @update:model-value="handleProposalChange"
        />
      </div>
    </div>

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('PIX.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('PIX.COMMON.SAVE')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
