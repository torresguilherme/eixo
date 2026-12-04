<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  proposal: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  email: '',
  subject: '',
  message: '',
});

// A simple shape check, enough to stop obvious typos before hitting the API.
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const emailError = computed(() => {
  const email = form.email.trim();
  if (!email) return t('PROPOSALS.DETAIL.EMAIL.REQUIRED_RECIPIENT');
  if (!EMAIL_PATTERN.test(email))
    return t('PROPOSALS.DETAIL.EMAIL.INVALID_RECIPIENT');
  return '';
});

const resetForm = () => {
  form.email = props.proposal?.contact?.email || '';
  form.subject = '';
  form.message = '';
};

watch(() => props.proposal, resetForm, { immediate: true });

const handleSubmit = () => {
  if (emailError.value) return;
  emit('submit', {
    email: form.email.trim(),
    subject: form.subject.trim(),
    message: form.message.trim(),
  });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.email"
      type="email"
      :label="t('PROPOSALS.DETAIL.EMAIL.RECIPIENT')"
      :placeholder="t('PROPOSALS.DETAIL.EMAIL.RECIPIENT_PLACEHOLDER')"
      :message="emailError"
      :message-type="emailError ? 'error' : 'info'"
      autofocus
    />

    <Input
      v-model="form.subject"
      :label="t('PROPOSALS.DETAIL.EMAIL.SUBJECT')"
      :placeholder="t('PROPOSALS.DETAIL.EMAIL.SUBJECT_PLACEHOLDER')"
    />

    <TextArea
      v-model="form.message"
      :label="t('PROPOSALS.DETAIL.EMAIL.MESSAGE')"
      :placeholder="t('PROPOSALS.DETAIL.EMAIL.MESSAGE_PLACEHOLDER')"
      :max-length="5000"
      show-character-count
      auto-height
      resize
    />

    <p class="mb-0 text-xs text-n-slate-11">
      {{ t('PROPOSALS.DETAIL.EMAIL.HELP') }}
    </p>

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
        :label="t('PROPOSALS.DETAIL.EMAIL.SEND')"
        :is-loading="isSubmitting"
        :disabled="Boolean(emailError)"
      />
    </div>
  </form>
</template>
