<script setup>
import { computed, ref } from 'vue';
import { useStore } from 'vuex';
import { useI18n } from 'vue-i18n';
import VueHcaptcha from '@hcaptcha/vue3-hcaptcha';
import NextButton from 'dashboard/components-next/button/Button.vue';
import Notice from './Notice.vue';
import { resendConfirmation } from '../../api/auth';
import { AUTH_FAILURE, authFailure } from '../../helpers/authErrors';

const props = defineProps({
  email: { type: String, default: '' },
  redirectUrl: { type: String, default: '' },
  label: { type: String, required: true },
  successMessage: { type: String, required: true },
  // Returns false to stop the request, for example when the address is not valid.
  validate: { type: Function, default: () => true },
});

const { t } = useI18n();
const store = useStore();

const globalConfig = computed(() => store.getters['globalConfig/get']);
const isSending = ref(false);
const hCaptcha = ref(null);
const notice = ref({ message: '', tone: 'info' });
let captchaToken = '';

const performResend = async () => {
  isSending.value = true;
  try {
    await resendConfirmation({
      email: props.email,
      hCaptchaClientResponse: captchaToken,
      redirectUrl: props.redirectUrl,
    });
    notice.value = { message: props.successMessage, tone: 'info' };
  } catch (error) {
    notice.value = {
      message:
        authFailure(error) === AUTH_FAILURE.RATE_LIMIT
          ? t('LOGIN.API.RATE_LIMIT')
          : t('REGISTER.VERIFY_EMAIL.RESEND_ERROR'),
      tone: 'error',
    };
  } finally {
    isSending.value = false;
    captchaToken = '';
    if (globalConfig.value.hCaptchaSiteKey) {
      hCaptcha.value.reset();
    }
  }
};

const submit = () => {
  if (isSending.value || !props.validate()) return;
  if (globalConfig.value.hCaptchaSiteKey) {
    hCaptcha.value.execute();
  } else {
    performResend();
  }
};

const onCaptchaVerified = token => {
  captchaToken = token;
  performResend();
};

const onCaptchaError = () => {
  isSending.value = false;
  captchaToken = '';
  hCaptcha.value.reset();
};
</script>

<template>
  <form class="flex flex-col gap-5" novalidate @submit.prevent="submit">
    <VueHcaptcha
      v-if="globalConfig.hCaptchaSiteKey"
      ref="hCaptcha"
      size="invisible"
      :sitekey="globalConfig.hCaptchaSiteKey"
      @verify="onCaptchaVerified"
      @error="onCaptchaError"
      @expired="onCaptchaError"
      @challenge-expired="onCaptchaError"
      @closed="onCaptchaError"
    />
    <slot />
    <Notice :message="notice.message" :tone="notice.tone" />
    <NextButton
      lg
      type="submit"
      data-testid="resend_email_button"
      class="w-full"
      :label="label"
      :is-loading="isSending"
    />
  </form>
</template>
