<script setup>
import { ref, computed, reactive } from 'vue';
import DOMPurify from 'dompurify';
import { useVuelidate } from '@vuelidate/core';
import { required, minLength, email } from '@vuelidate/validators';
import { useStore } from 'vuex';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import VueHcaptcha from '@hcaptcha/vue3-hcaptcha';
import FormInput from '../../../../../components/Form/Input.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import Notice from '../../../../../components/Form/Notice.vue';
import PasswordRequirements from '../../../../../components/Form/PasswordRequirements.vue';
import { AUTH_FAILURE, authFailure } from '../../../../../helpers/authErrors';
import { isValidPassword } from 'shared/helpers/Validators';
import GoogleOAuthButton from '../../../../../components/GoogleOauth/Button.vue';
import { register } from '../../../../../api/auth';
import * as CompanyEmailValidator from 'company-email-validator';

const props = defineProps({
  shopifyPendingInstall: {
    type: String,
    default: '',
  },
});

const MIN_PASSWORD_LENGTH = 6;

const store = useStore();
const { t } = useI18n();
const router = useRouter();

const hCaptcha = ref(null);
const formError = ref('');
const isSignupInProgress = ref(false);

const credentials = reactive({
  email: '',
  password: '',
  hCaptchaClientResponse: '',
});

const rules = {
  credentials: {
    email: {
      required,
      email,
      businessEmailValidator(value) {
        return CompanyEmailValidator.isCompanyEmail(value);
      },
    },
    password: {
      required,
      isValidPassword,
      minLength: minLength(MIN_PASSWORD_LENGTH),
    },
  },
};

const v$ = useVuelidate(rules, { credentials });

const globalConfig = computed(() => store.getters['globalConfig/get']);

// The legal links come from the installation config, so the signup copy only
// carries placeholders for them.
const termsLink = computed(() =>
  t('REGISTER.TERMS_ACCEPT', {
    termsUrl: globalConfig.value.termsURL || '#',
    privacyUrl: globalConfig.value.privacyURL || '#',
  })
);

const sanitizedTermsLink = computed(() => DOMPurify.sanitize(termsLink.value));

const allowedLoginMethods = computed(
  () => window.chatwootConfig.allowedLoginMethods || ['email']
);

const showGoogleOAuth = computed(
  () =>
    !props.shopifyPendingInstall &&
    allowedLoginMethods.value.includes('google_oauth') &&
    Boolean(window.chatwootConfig.googleOAuthClientId)
);

const failureMessage = error => {
  const failure = authFailure(error);
  if (failure === AUTH_FAILURE.RATE_LIMIT) return t('LOGIN.API.RATE_LIMIT');
  if (failure === AUTH_FAILURE.CONNECTION) {
    return t('REGISTER.API.ERROR_MESSAGE');
  }
  return error?.message || t('REGISTER.API.ERROR_MESSAGE');
};

const performRegistration = async () => {
  isSignupInProgress.value = true;
  try {
    await register({
      ...credentials,
      shopifyPendingInstallToken: props.shopifyPendingInstall,
    });
    router.push({
      name: 'auth_verify_email',
      state: { email: credentials.email },
    });
  } catch (error) {
    if (globalConfig.value.hCaptchaSiteKey) {
      hCaptcha.value.reset();
      credentials.hCaptchaClientResponse = '';
    }
    formError.value = failureMessage(error);
  } finally {
    isSignupInProgress.value = false;
  }
};

const submit = () => {
  if (isSignupInProgress.value) return;
  formError.value = '';
  v$.value.$touch();
  if (v$.value.$invalid) {
    const field = v$.value.credentials.email.$invalid
      ? 'email_address'
      : 'password';
    document.getElementById(field)?.focus();
    return;
  }
  isSignupInProgress.value = true;
  if (globalConfig.value.hCaptchaSiteKey) {
    hCaptcha.value.execute();
  } else {
    performRegistration();
  }
};

const onRecaptchaVerified = token => {
  credentials.hCaptchaClientResponse = token;
  performRegistration();
};

const onCaptchaError = () => {
  isSignupInProgress.value = false;
  credentials.hCaptchaClientResponse = '';
  hCaptcha.value.reset();
};
</script>

<template>
  <div>
    <GoogleOAuthButton v-if="showGoogleOAuth" class="mb-5">
      {{ $t('REGISTER.OAUTH.GOOGLE_SIGNUP') }}
    </GoogleOAuthButton>
    <form class="flex flex-col gap-5" novalidate @submit.prevent="submit">
      <FormInput
        v-model="credentials.email"
        type="email"
        name="email_address"
        autocomplete="username"
        required
        :label="$t('REGISTER.EMAIL.LABEL')"
        :placeholder="$t('LOGIN.EMAIL.PLACEHOLDER')"
        :has-error="v$.credentials.email.$error"
        :error-message="$t('REGISTER.EMAIL.ERROR')"
      />
      <div class="flex flex-col gap-2.5">
        <FormInput
          v-model="credentials.password"
          type="password"
          name="password"
          autocomplete="new-password"
          aria-describedby="password_requirements"
          required
          :label="$t('LOGIN.PASSWORD.LABEL')"
          :has-error="v$.credentials.password.$error"
        />
        <PasswordRequirements
          id="password_requirements"
          :password="credentials.password"
          :show-missing="v$.credentials.password.$error"
        />
      </div>
      <VueHcaptcha
        v-if="globalConfig.hCaptchaSiteKey"
        ref="hCaptcha"
        size="invisible"
        :sitekey="globalConfig.hCaptchaSiteKey"
        @verify="onRecaptchaVerified"
        @error="onCaptchaError"
        @expired="onCaptchaError"
        @challenge-expired="onCaptchaError"
        @closed="onCaptchaError"
      />
      <Notice :message="formError" />
      <NextButton
        lg
        type="submit"
        data-testid="submit_button"
        class="w-full"
        :label="$t('REGISTER.SUBMIT')"
        :disabled="isSignupInProgress"
        :is-loading="isSignupInProgress"
      />
    </form>
    <p
      class="mt-5 mb-0 text-xs leading-5 text-n-slate-11 [&>a]:text-n-slate-12 [&>a]:underline [&>a]:underline-offset-2"
      v-html="sanitizedTermsLink"
    />
  </div>
</template>
