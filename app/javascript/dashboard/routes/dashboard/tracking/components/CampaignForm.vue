<script setup>
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import {
  DEFAULT_TRACKING_CURRENCY,
  OBJECTIVE_OPTIONS,
  PROVIDER_OPTIONS,
  STATUS_OPTIONS,
} from 'dashboard/helper/tracking/constants';

const props = defineProps({
  campaign: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  name: '',
  provider: 'manual',
  objective: 'leads',
  status: 'active',
  budget: '',
  spend: '',
  currency: DEFAULT_TRACKING_CURRENCY,
  startDate: '',
  endDate: '',
  utmSource: '',
  utmMedium: '',
  utmCampaign: '',
  isPaid: false,
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('TRACKING.CAMPAIGNS.FORM.REQUIRED_NAME')
);

const providerOptions = computed(() =>
  PROVIDER_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const objectiveOptions = computed(() =>
  OBJECTIVE_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const statusOptions = computed(() =>
  STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const resetForm = () => {
  const campaign = props.campaign || {};
  form.name = campaign.name || '';
  form.provider = campaign.provider || 'manual';
  form.objective = campaign.objective || 'leads';
  form.status = campaign.status || 'active';
  form.budget = campaign.budget ?? '';
  form.spend = campaign.spend ?? '';
  form.currency = campaign.currency || DEFAULT_TRACKING_CURRENCY;
  form.startDate = campaign.startDate || '';
  form.endDate = campaign.endDate || '';
  form.utmSource = campaign.utmSource || '';
  form.utmMedium = campaign.utmMedium || '';
  form.utmCampaign = campaign.utmCampaign || '';
  form.isPaid = Boolean(campaign.isPaid);
};

watch(() => props.campaign, resetForm, { immediate: true });

const handleSubmit = () => {
  if (nameError.value) return;
  emit('submit', { ...form, id: props.campaign?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('TRACKING.CAMPAIGNS.FORM.NAME')"
      :message="nameError"
      :message-type="nameError ? 'error' : 'info'"
      autofocus
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('TRACKING.CAMPAIGNS.FORM.PROVIDER') }}
        </span>
        <Select
          v-model="form.provider"
          :options="providerOptions"
          :placeholder="t('TRACKING.CAMPAIGNS.FORM.PROVIDER')"
          :aria-label="t('TRACKING.CAMPAIGNS.FORM.PROVIDER')"
          class="w-full"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('TRACKING.CAMPAIGNS.FORM.OBJECTIVE') }}
        </span>
        <Select
          v-model="form.objective"
          :options="objectiveOptions"
          :placeholder="t('TRACKING.CAMPAIGNS.FORM.OBJECTIVE')"
          :aria-label="t('TRACKING.CAMPAIGNS.FORM.OBJECTIVE')"
          class="w-full"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('TRACKING.CAMPAIGNS.FORM.STATUS') }}
        </span>
        <Select
          v-model="form.status"
          :options="statusOptions"
          :aria-label="t('TRACKING.CAMPAIGNS.FORM.STATUS')"
          class="w-full"
        />
      </label>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <MoneyInput
        v-model="form.budget"
        :currency="form.currency"
        :label="t('TRACKING.CAMPAIGNS.FORM.BUDGET')"
      />
      <MoneyInput
        v-model="form.spend"
        :currency="form.currency"
        :label="t('TRACKING.CAMPAIGNS.FORM.SPEND')"
      />
      <Input
        v-model="form.currency"
        :label="t('TRACKING.CAMPAIGNS.FORM.CURRENCY')"
      />
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.startDate"
        type="date"
        :label="t('TRACKING.CAMPAIGNS.FORM.START_DATE')"
      />
      <Input
        v-model="form.endDate"
        type="date"
        :label="t('TRACKING.CAMPAIGNS.FORM.END_DATE')"
      />
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <Input
        v-model="form.utmSource"
        :label="t('TRACKING.CAMPAIGNS.FORM.UTM_SOURCE')"
      />
      <Input
        v-model="form.utmMedium"
        :label="t('TRACKING.CAMPAIGNS.FORM.UTM_MEDIUM')"
      />
      <Input
        v-model="form.utmCampaign"
        :label="t('TRACKING.CAMPAIGNS.FORM.UTM_CAMPAIGN')"
      />
    </div>

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.isPaid" />
      <span class="text-sm text-n-slate-12">
        {{ t('TRACKING.CAMPAIGNS.FORM.IS_PAID') }}
      </span>
    </label>

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('TRACKING.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('TRACKING.COMMON.SAVE')"
        :is-loading="isSubmitting"
        :disabled="Boolean(nameError)"
      />
    </div>
  </form>
</template>
