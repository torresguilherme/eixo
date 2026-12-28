<script setup>
import { computed, reactive, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useStore } from 'vuex';
import { useVuelidate } from '@vuelidate/core';
import { email, minLength, required } from '@vuelidate/validators';
import VueHcaptcha from '@hcaptcha/vue3-hcaptcha';
import NextButton from 'dashboard/components-next/button/Button.vue';
import { HOSTED_DEMO_LINKS } from 'shared/constants/hostedDemo';
import { isValidPassword } from 'shared/helpers/Validators';
import { registerHostedDemo } from '../../../../../api/auth';
import { AUTH_FAILURE, authFailure } from '../../../../../helpers/authErrors';
import FormInput from '../../../../../components/Form/Input.vue';
import Notice from '../../../../../components/Form/Notice.vue';
import PasswordRequirements from '../../../../../components/Form/PasswordRequirements.vue';

const MIN_PASSWORD_LENGTH = 6;
const MAX_NAME_LENGTH = 150;
const MAX_EMAIL_LENGTH = 254;
const MAX_PASSWORD_LENGTH = 128;
const store = useStore();
const router = useRouter();
const { t } = useI18n();
const captcha = ref(null);
const isSubmitting = ref(false);
const errorMessage = ref('');
const form = reactive({
  user_full_name: '',
  account_name: '',
  email: '',
  password: '',
  accept_terms: false,
});

const captchaSiteKey = computed(
  () => store.getters['globalConfig/get']?.hCaptchaSiteKey
);
const v$ = useVuelidate(
  {
    user_full_name: { required },
    account_name: { required },
    email: { email, required },
    password: {
      required,
      minLength: minLength(MIN_PASSWORD_LENGTH),
      isValidPassword,
    },
    accept_terms: { accepted: value => value === true },
  },
  form
);

const register = async token => {
  if (!isSubmitting.value) return;

  try {
    await registerHostedDemo({
      ...form,
      ...(token ? { h_captcha_client_response: token } : {}),
    });
    await router.push({
      name: 'auth_verify_email',
      state: { email: form.email },
    });
  } catch (error) {
    captcha.value?.reset();
    const failure = authFailure(error);
    errorMessage.value =
      failure === AUTH_FAILURE.RATE_LIMIT
        ? t('LOGIN.API.RATE_LIMIT')
        : t('HOSTED_DEMO.SIGNUP.ERROR');
  } finally {
    isSubmitting.value = false;
  }
};

const onCaptchaError = () => {
  captcha.value?.reset();
  isSubmitting.value = false;
  errorMessage.value = t('HOSTED_DEMO.SIGNUP.CAPTCHA_ERROR');
};

const submit = () => {
  if (isSubmitting.value) return;
  errorMessage.value = '';
  v$.value.$touch();
  if (v$.value.$invalid) {
    const invalid = Object.keys(form).find(field => v$.value[field].$invalid);
    document.getElementById(invalid)?.focus();
    return;
  }
  isSubmitting.value = true;
  if (captchaSiteKey.value) {
    captcha.value.execute();
  } else {
    register();
  }
};
</script>

<template>
  <form class="flex flex-col gap-4" novalidate @submit.prevent="submit">
    <div class="grid gap-4 sm:grid-cols-2">
      <FormInput
        v-model.trim="form.user_full_name"
        name="user_full_name"
        :maxlength="MAX_NAME_LENGTH"
        autocomplete="name"
        required
        :label="$t('REGISTER.FULL_NAME.LABEL')"
        :has-error="v$.user_full_name.$error"
        :error-message="$t('HOSTED_DEMO.SIGNUP.REQUIRED')"
      />
      <FormInput
        v-model.trim="form.account_name"
        name="account_name"
        :maxlength="MAX_NAME_LENGTH"
        autocomplete="organization"
        required
        :label="$t('REGISTER.COMPANY_NAME.LABEL')"
        :has-error="v$.account_name.$error"
        :error-message="$t('HOSTED_DEMO.SIGNUP.REQUIRED')"
      />
    </div>
    <FormInput
      v-model.trim="form.email"
      name="email"
      type="email"
      :maxlength="MAX_EMAIL_LENGTH"
      autocomplete="username"
      required
      :label="$t('LOGIN.EMAIL.LABEL')"
      :has-error="v$.email.$error"
      :error-message="$t('LOGIN.EMAIL.ERROR')"
    />
    <div class="flex flex-col gap-2">
      <FormInput
        v-model="form.password"
        name="password"
        type="password"
        :maxlength="MAX_PASSWORD_LENGTH"
        autocomplete="new-password"
        aria-describedby="hosted_demo_password_requirements"
        required
        :label="$t('LOGIN.PASSWORD.LABEL')"
        :has-error="v$.password.$error"
      />
      <PasswordRequirements
        id="hosted_demo_password_requirements"
        :password="form.password"
        :show-missing="v$.password.$error"
      />
    </div>
    <div class="flex items-start gap-3 text-sm">
      <input
        id="accept_terms"
        v-model="form.accept_terms"
        class="mt-0.5 size-4 shrink-0"
        type="checkbox"
        required
        :aria-invalid="v$.accept_terms.$error"
        :aria-describedby="
          v$.accept_terms.$error
            ? 'hosted_demo_terms_error'
            : 'hosted_demo_terms'
        "
      />
      <div class="flex flex-col gap-1">
        <label class="cursor-pointer" for="accept_terms">
          {{ $t('HOSTED_DEMO.SIGNUP.CONSENT') }}
        </label>
        <div id="hosted_demo_terms" class="flex flex-wrap gap-x-3">
          <a
            :href="HOSTED_DEMO_LINKS.terms"
            class="text-link"
            target="_blank"
            rel="noopener noreferrer"
          >
            {{ $t('HOSTED_DEMO.LINKS.TERMS') }}
          </a>
          <a
            :href="HOSTED_DEMO_LINKS.privacy"
            class="text-link"
            target="_blank"
            rel="noopener noreferrer"
          >
            {{ $t('HOSTED_DEMO.LINKS.PRIVACY') }}
          </a>
        </div>
        <span
          v-if="v$.accept_terms.$error"
          id="hosted_demo_terms_error"
          class="text-n-ruby-11"
        >
          {{ $t('HOSTED_DEMO.SIGNUP.CONSENT_REQUIRED') }}
        </span>
      </div>
    </div>
    <VueHcaptcha
      v-if="captchaSiteKey"
      ref="captcha"
      size="invisible"
      :sitekey="captchaSiteKey"
      @verify="register"
      @error="onCaptchaError"
      @expired="onCaptchaError"
      @challenge-expired="onCaptchaError"
      @closed="onCaptchaError"
    />
    <Notice :message="errorMessage" />
    <NextButton
      lg
      type="submit"
      class="w-full"
      :label="$t('HOSTED_DEMO.SIGNUP.SUBMIT')"
      :disabled="isSubmitting"
      :is-loading="isSubmitting"
    />
  </form>
</template>
