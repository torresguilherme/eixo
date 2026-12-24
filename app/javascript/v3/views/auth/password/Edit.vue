<script setup>
import { onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useVuelidate } from '@vuelidate/core';
import { required, minLength, helpers } from '@vuelidate/validators';
import { DEFAULT_REDIRECT_URL } from 'dashboard/constants/globals';
import { isValidPassword } from 'shared/helpers/Validators';
import { setNewPassword } from '../../../api/auth';
import { AUTH_FAILURE, authFailure } from '../../../helpers/authErrors';
import { getLoginRedirectURL, getMfaSignInURL } from 'v3/helpers/AuthHelper';
import AuthLayout from '../../../components/Layout/AuthLayout.vue';
import FormInput from '../../../components/Form/Input.vue';
import Notice from '../../../components/Form/Notice.vue';
import PasswordRequirements from '../../../components/Form/PasswordRequirements.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  resetPasswordToken: { type: String, default: '' },
  redirectUrl: { type: String, default: '' },
  ssoAccountId: { type: String, default: '' },
});

const MIN_PASSWORD_LENGTH = 6;
const { t } = useI18n();

const credentials = ref({ password: '', confirmPassword: '' });
const isLoading = ref(false);
const errorMessage = ref('');
const linkRefused = ref(false);

const v$ = useVuelidate(
  {
    credentials: {
      password: {
        required,
        minLength: minLength(MIN_PASSWORD_LENGTH),
        isValidPassword,
      },
      confirmPassword: {
        required,
        sameAsPassword: helpers.withParams(
          {},
          value => value === credentials.value.password
        ),
      },
    },
  },
  { credentials }
);

onMounted(() => {
  if (!props.resetPasswordToken) window.location = DEFAULT_REDIRECT_URL;
});

const goAhead = user => {
  if (user?.redirectUrl) {
    window.location = getMfaSignInURL({
      loginUrl: user.redirectUrl,
      redirectUrl: props.redirectUrl,
      ssoAccountId: props.ssoAccountId,
    });
    return;
  }
  window.location = props.redirectUrl
    ? getLoginRedirectURL({
        redirectUrl: props.redirectUrl,
        ssoAccountId: props.ssoAccountId,
        user,
      })
    : DEFAULT_REDIRECT_URL;
};

const showFailure = error => {
  const failure = authFailure(error);
  linkRefused.value = failure === AUTH_FAILURE.REFUSED;
  if (linkRefused.value) {
    errorMessage.value = t('SET_NEW_PASSWORD.API.INVALID_LINK');
  } else if (failure === AUTH_FAILURE.RATE_LIMIT) {
    errorMessage.value = t('LOGIN.API.RATE_LIMIT');
  } else {
    errorMessage.value = t('SET_NEW_PASSWORD.API.ERROR_MESSAGE');
  }
};

const submitForm = async () => {
  if (isLoading.value) return;
  errorMessage.value = '';
  linkRefused.value = false;
  v$.value.$touch();
  if (v$.value.$invalid) {
    const field = v$.value.credentials.password.$invalid
      ? 'password'
      : 'confirm_password';
    document.getElementById(field)?.focus();
    return;
  }

  isLoading.value = true;
  try {
    goAhead(
      await setNewPassword({
        confirmPassword: credentials.value.confirmPassword,
        password: credentials.value.password,
        resetPasswordToken: props.resetPasswordToken,
      })
    );
  } catch (error) {
    isLoading.value = false;
    showFailure(error);
  }
};
</script>

<template>
  <AuthLayout :title="$t('SET_NEW_PASSWORD.TITLE')">
    <form class="flex flex-col gap-5" novalidate @submit.prevent="submitForm">
      <div class="flex flex-col gap-2.5">
        <FormInput
          v-model="credentials.password"
          name="password"
          type="password"
          autocomplete="new-password"
          aria-describedby="password_requirements"
          required
          :label="$t('SET_NEW_PASSWORD.PASSWORD.LABEL')"
          :has-error="v$.credentials.password.$error"
        />
        <PasswordRequirements
          id="password_requirements"
          :password="credentials.password"
          :show-missing="v$.credentials.password.$error"
        />
      </div>
      <FormInput
        v-model="credentials.confirmPassword"
        name="confirm_password"
        type="password"
        autocomplete="new-password"
        required
        :label="$t('SET_NEW_PASSWORD.CONFIRM_PASSWORD.LABEL')"
        :has-error="v$.credentials.confirmPassword.$error"
        :error-message="$t('SET_NEW_PASSWORD.CONFIRM_PASSWORD.ERROR')"
      />
      <Notice :message="errorMessage">
        <router-link
          v-if="linkRefused"
          :to="{ name: 'auth_reset_password' }"
          class="font-medium underline underline-offset-4"
        >
          {{ $t('SET_NEW_PASSWORD.REQUEST_NEW_LINK') }}
        </router-link>
      </Notice>
      <NextButton
        lg
        type="submit"
        data-testid="submit_button"
        class="w-full"
        :label="$t('SET_NEW_PASSWORD.SUBMIT')"
        :disabled="isLoading"
        :is-loading="isLoading"
      />
    </form>
  </AuthLayout>
</template>
