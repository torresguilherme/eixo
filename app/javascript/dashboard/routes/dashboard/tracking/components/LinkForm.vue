<script setup>
import { DEFAULT_TRACKING_CURRENCY } from 'dashboard/helper/tracking/constants';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  link: { type: Object, default: null },
  campaigns: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  name: '',
  source: '',
  medium: '',
  campaign: '',
  content: '',
  term: '',
  message: '',
  whatsappNumber: '',
  investment: '',
  active: true,
  trackingCampaignId: '',
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('TRACKING.LINKS.FORM.REQUIRED_NAME')
);

const campaignOptions = computed(() => [
  { value: '', label: t('TRACKING.COMMON.NONE') },
  ...props.campaigns.map(campaign => ({
    value: campaign.id,
    label: campaign.name,
  })),
]);

const resetForm = () => {
  const link = props.link || {};
  form.name = link.name || '';
  form.source = link.source || '';
  form.medium = link.medium || '';
  form.campaign = link.campaign || '';
  form.content = link.content || '';
  form.term = link.term || '';
  form.message = link.message || '';
  form.whatsappNumber = link.whatsappNumber || '';
  form.investment = link.investment ?? '';
  form.active = link.active === undefined ? true : Boolean(link.active);
  form.trackingCampaignId = link.trackingCampaignId ?? '';
};

watch(() => props.link, resetForm, { immediate: true });

const handleSubmit = () => {
  if (nameError.value) return;
  emit('submit', { ...form, id: props.link?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('TRACKING.LINKS.FORM.NAME')"
      :message="nameError"
      :message-type="nameError ? 'error' : 'info'"
      autofocus
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input v-model="form.source" :label="t('TRACKING.LINKS.FORM.SOURCE')" />
      <Input v-model="form.medium" :label="t('TRACKING.LINKS.FORM.MEDIUM')" />
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.campaign"
        :label="t('TRACKING.LINKS.FORM.CAMPAIGN')"
      />
      <Input v-model="form.content" :label="t('TRACKING.LINKS.FORM.CONTENT')" />
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input v-model="form.term" :label="t('TRACKING.LINKS.FORM.TERM')" />
      <MoneyInput
        v-model="form.investment"
        :currency="DEFAULT_TRACKING_CURRENCY"
        :label="t('TRACKING.LINKS.FORM.INVESTMENT')"
      />
    </div>

    <TextArea
      v-model="form.message"
      :label="t('TRACKING.LINKS.FORM.MESSAGE')"
      :max-length="500"
      show-character-count
    />

    <Input
      v-model="form.whatsappNumber"
      :label="t('TRACKING.LINKS.FORM.WHATSAPP_NUMBER')"
      :message="t('TRACKING.LINKS.FORM.WHATSAPP_HELP')"
    />

    <label class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('TRACKING.LINKS.FORM.CAMPAIGN_LABEL') }}
      </span>
      <Select
        v-model="form.trackingCampaignId"
        :options="campaignOptions"
        :aria-label="t('TRACKING.LINKS.FORM.CAMPAIGN_LABEL')"
        class="w-full"
      />
    </label>

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('TRACKING.LINKS.FORM.ACTIVE') }}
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
