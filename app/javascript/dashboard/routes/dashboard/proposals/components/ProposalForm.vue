<script setup>
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { toMoneyParam } from 'dashboard/helper/money';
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
import { useAdmin } from 'dashboard/composables/useAdmin';
import {
  DEFAULT_PROPOSAL_CURRENCY,
  DISCOUNT_TYPE_OPTIONS,
  PROPOSAL_STATUS_OPTIONS,
} from 'dashboard/helper/proposals/constants';
import ProposalItemsEditor from './ProposalItemsEditor.vue';

const props = defineProps({
  proposal: { type: Object, default: null },
  templates: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { touch, reveal, attempt } = useRevealErrors();
const { isAdmin } = useAdmin();

const emptyItem = () => ({
  catalogProductId: '',
  name: '',
  description: '',
  quantity: 1,
  unitPrice: '',
  discount: '',
  removed: false,
});

const form = reactive({
  title: '',
  currency: DEFAULT_PROPOSAL_CURRENCY,
  validUntil: '',
  status: 'draft',
  contactId: '',
  dealId: '',
  proposalTemplateId: '',
  discountType: 'percentage',
  discountValue: '',
  notes: '',
  terms: '',
  items: [emptyItem()],
});

const contactOptions = ref([]);
const dealOptions = ref([]);
const contactLabel = ref('');
const dealLabel = ref('');
const isLoadingContacts = ref(false);
const isLoadingDeals = ref(false);

const isEdit = computed(() => Boolean(props.proposal?.id));

const titleError = computed(() =>
  form.title.trim() ? '' : t('PROPOSALS.FORM.REQUIRED_TITLE')
);

// Only an administrator may record the customer decision (accepted/rejected)
// or reopen an expired proposal; a member moves a draft along to "sent".
const statusOptions = computed(() =>
  (isAdmin.value
    ? PROPOSAL_STATUS_OPTIONS
    : PROPOSAL_STATUS_OPTIONS.filter(option =>
        ['draft', 'sent'].includes(option.value)
      )
  ).map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const discountTypeOptions = computed(() =>
  DISCOUNT_TYPE_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const templateOptions = computed(() => [
  { value: '', label: t('PROPOSALS.FORM.TEMPLATE_NONE') },
  ...props.templates.map(template => ({
    value: template.id,
    label: template.name,
  })),
]);

const toContactOption = contact => ({
  value: contact.id,
  label: contact.email ? `${contact.name} (${contact.email})` : contact.name,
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

const handleContactChange = value => {
  form.contactId = value;
  const option = contactOptions.value.find(item => item.value === value);
  contactLabel.value = option?.label || '';
};

const handleDealChange = value => {
  form.dealId = value;
  const option = dealOptions.value.find(item => item.value === value);
  dealLabel.value = option?.label || '';
};

const resetForm = () => {
  const proposal = props.proposal || {};
  form.title = proposal.title || '';
  form.currency = proposal.currency || DEFAULT_PROPOSAL_CURRENCY;
  form.validUntil = proposal.validUntil || '';
  form.status = proposal.status || 'draft';
  form.contactId = proposal.contactId ?? '';
  form.dealId = proposal.dealId ?? '';
  form.proposalTemplateId = proposal.proposalTemplateId ?? '';
  form.discountType = proposal.discountType || 'percentage';
  form.discountValue = proposal.discountValue ?? '';
  form.notes = proposal.notes || '';
  form.terms = proposal.terms || '';
  form.items = (proposal.proposalItems || []).map(item => ({
    id: item.id,
    catalogProductId: item.catalogProductId ?? '',
    name: item.name || '',
    description: item.description || '',
    quantity: item.quantity ?? 1,
    unitPrice: item.unitPrice ?? '',
    discount: item.discount ?? '',
    removed: false,
  }));
  if (!form.items.length) form.items = [emptyItem()];

  contactLabel.value = proposal.contact?.name || '';
  dealLabel.value = proposal.deal?.name || '';
};

watch(() => props.proposal, resetForm, { immediate: true });

const toNumber = (value, fallback = 0) => {
  if (value === '' || value === null || value === undefined) return fallback;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? fallback : parsed;
};

// Untouched trailing rows are discarded so an empty form never posts an item
// without a name (which the API rejects).
const isBlankItem = item => !item.id && !item.removed && !`${item.name}`.trim();

const buildItemsAttributes = () =>
  form.items
    .filter(item => !isBlankItem(item))
    .map((item, index) => ({
      ...(item.id ? { id: item.id } : {}),
      name: item.name,
      description: item.description || null,
      quantity: toNumber(item.quantity, 1),
      unit_price: toMoneyParam(item.unitPrice),
      discount: toMoneyParam(item.discount),
      position: index,
      catalog_product_id: item.catalogProductId || null,
      ...(item.removed ? { _destroy: true } : {}),
    }));

const buildPayload = () => ({
  title: form.title,
  status: form.status,
  currency: form.currency || DEFAULT_PROPOSAL_CURRENCY,
  valid_until: form.validUntil || null,
  notes: form.notes || null,
  terms: form.terms || null,
  discount_type: form.discountType,
  discount_value:
    form.discountType === 'fixed'
      ? toMoneyParam(form.discountValue)
      : toNumber(form.discountValue, 0),
  contact_id: form.contactId || null,
  deal_id: form.dealId || null,
  proposal_template_id: form.proposalTemplateId || null,
  proposal_items_attributes: buildItemsAttributes(),
});

const handleSubmit = () => {
  attempt();
  if (titleError.value) return;
  emit('submit', { payload: buildPayload(), isEdit: isEdit.value });
};
</script>

<template>
  <form class="flex flex-col gap-5" @submit.prevent="handleSubmit">
    <Input
      v-model="form.title"
      :label="t('PROPOSALS.FORM.TITLE')"
      :placeholder="t('PROPOSALS.FORM.TITLE_PLACEHOLDER')"
      :message="reveal('title', titleError)"
      :message-type="reveal('title', titleError) ? 'error' : 'info'"
      autofocus
      @blur="touch('title')"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <Input
        v-model="form.currency"
        :label="t('PROPOSALS.FORM.CURRENCY')"
        :placeholder="DEFAULT_PROPOSAL_CURRENCY"
      />
      <Input
        v-model="form.validUntil"
        type="date"
        :label="t('PROPOSALS.FORM.VALID_UNTIL')"
      />
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.FORM.STATUS') }}
        </span>
        <Select
          v-model="form.status"
          :options="statusOptions"
          :aria-label="t('PROPOSALS.FORM.STATUS')"
          class="w-full"
        />
      </label>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.FORM.CONTACT') }}
        </span>
        <ComboBox
          :model-value="form.contactId"
          :options="contactOptions"
          :placeholder="t('PROPOSALS.FORM.CONTACT')"
          :display-label="contactLabel || String(form.contactId || '')"
          :loading="isLoadingContacts"
          use-api-results
          @open="searchContacts('')"
          @search="searchContacts"
          @update:model-value="handleContactChange"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.FORM.DEAL') }}
        </span>
        <ComboBox
          :model-value="form.dealId"
          :options="dealOptions"
          :placeholder="t('PROPOSALS.FORM.DEAL')"
          :display-label="dealLabel || String(form.dealId || '')"
          :loading="isLoadingDeals"
          use-api-results
          @open="searchDeals('')"
          @search="searchDeals"
          @update:model-value="handleDealChange"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.FORM.TEMPLATE') }}
        </span>
        <Select
          v-model="form.proposalTemplateId"
          :options="templateOptions"
          :aria-label="t('PROPOSALS.FORM.TEMPLATE')"
          class="w-full"
        />
      </label>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.FORM.DISCOUNT_TYPE') }}
        </span>
        <Select
          v-model="form.discountType"
          :options="discountTypeOptions"
          :aria-label="t('PROPOSALS.FORM.DISCOUNT_TYPE')"
          class="w-full"
        />
      </label>
      <!-- A percentage stays a plain number; a fixed discount is money. -->
      <MoneyInput
        v-if="form.discountType === 'fixed'"
        v-model="form.discountValue"
        :currency="form.currency"
        :label="t('PROPOSALS.FORM.DISCOUNT_VALUE')"
      />
      <Input
        v-else
        v-model="form.discountValue"
        type="number"
        min="0"
        max="100"
        :label="t('PROPOSALS.FORM.DISCOUNT_VALUE')"
      />
    </div>

    <ProposalItemsEditor
      v-model="form.items"
      :discount-type="form.discountType"
      :discount-value="form.discountValue"
      :currency="form.currency"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <TextArea
        v-model="form.notes"
        :label="t('PROPOSALS.FORM.NOTES')"
        :max-length="5000"
        show-character-count
        auto-height
        resize
      />
      <TextArea
        v-model="form.terms"
        :label="t('PROPOSALS.FORM.TERMS')"
        :max-length="5000"
        show-character-count
        auto-height
        resize
      />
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
      />
    </div>
  </form>
</template>
