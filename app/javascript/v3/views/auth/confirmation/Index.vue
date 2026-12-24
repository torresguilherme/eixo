<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useVuelidate } from '@vuelidate/core';
import { required, email as emailRule } from '@vuelidate/validators';
import { verifyPasswordToken } from '../../../api/auth';
import {
  getLoginRedirectURL,
  getMfaSignInURL,
} from '../../../helpers/AuthHelper';
import { AUTH_FAILURE, authFailure } from '../../../helpers/authErrors';
import AuthLayout from '../../../components/Layout/AuthLayout.vue';
import FormInput from '../../../components/Form/Input.vue';
import ResendConfirmation from '../../../components/Form/ResendConfirmation.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import Spinner from 'shared/components/Spinner.vue';

const props = defineProps({
  ssoAccountId: { type: String, default: '' },
  confirmationToken: { type: String, default: '' },
  redirectUrl: { type: String, default: '' },
});

const STATE = {
  CHECKING: 'CHECKING',
  ALREADY_CONFIRMED: 'ALREADY_CONFIRMED',
  INVALID: 'INVALID',
  CONNECTION: 'CONNECTION',
};

const { t } = useI18n();
const router = useRouter();
const state = ref(STATE.CHECKING);
const email = ref('');
const v$ = useVuelidate({ email: { required, email: emailRule } }, { email });

const loginRoute = computed(() => ({
  name: 'login',
  query: {
    ...(props.redirectUrl ? { redirect_url: props.redirectUrl } : {}),
    ...(props.ssoAccountId ? { sso_account_id: props.ssoAccountId } : {}),
  },
}));

const failureState = error => {
  if (error.errorCode === 'already_confirmed') return STATE.ALREADY_CONFIRMED;
  return authFailure(error) === AUTH_FAILURE.REFUSED
    ? STATE.INVALID
    : STATE.CONNECTION;
};

const confirmToken = async () => {
  state.value = STATE.CHECKING;
  try {
    const user = await verifyPasswordToken({
      confirmationToken: props.confirmationToken,
    });
    window.location = user?.redirectUrl
      ? getMfaSignInURL({
          loginUrl: user.redirectUrl,
          redirectUrl: props.redirectUrl,
          ssoAccountId: props.ssoAccountId,
        })
      : getLoginRedirectURL({
          user,
          ssoAccountId: props.ssoAccountId,
          redirectUrl: props.redirectUrl,
        });
  } catch (error) {
    state.value = failureState(error);
  }
};

const validateEmail = () => {
  v$.value.$touch();
  if (!v$.value.$invalid) return true;
  document.getElementById('email_address')?.focus();
  return false;
};

onMounted(confirmToken);
</script>

<template>
  <div
    v-if="state === STATE.CHECKING"
    role="status"
    class="flex items-center justify-center w-full h-full min-h-screen bg-n-background"
  >
    <Spinner color-scheme="primary" size="" />
    <div class="ms-2 text-n-slate-11">{{ $t('CONFIRM_EMAIL') }}</div>
  </div>
  <AuthLayout
    v-else
    :title="t(`REGISTER.CONFIRMATION.${state}.TITLE`)"
    :description="t(`REGISTER.CONFIRMATION.${state}.DESCRIPTION`)"
  >
    <ResendConfirmation
      v-if="state === STATE.INVALID"
      :email="email"
      :redirect-url="redirectUrl"
      :validate="validateEmail"
      :label="$t('REGISTER.CONFIRMATION.INVALID.ACTION')"
      :success-message="$t('REGISTER.CONFIRMATION.INVALID.SENT')"
    >
      <FormInput
        v-model="email"
        name="email_address"
        type="email"
        autocomplete="username"
        required
        :label="$t('RESET_PASSWORD.EMAIL.LABEL')"
        :placeholder="$t('RESET_PASSWORD.EMAIL.PLACEHOLDER')"
        :has-error="v$.email.$error"
        :error-message="$t('RESET_PASSWORD.EMAIL.ERROR')"
      />
    </ResendConfirmation>
    <NextButton
      v-else-if="state === STATE.CONNECTION"
      lg
      type="button"
      class="w-full"
      data-testid="retry_button"
      :label="$t('REGISTER.CONFIRMATION.CONNECTION.ACTION')"
      @click="confirmToken"
    />
    <NextButton
      v-else
      lg
      type="button"
      class="w-full"
      data-testid="sign_in_button"
      :label="$t('REGISTER.CONFIRMATION.ALREADY_CONFIRMED.ACTION')"
      @click="router.push(loginRoute)"
    />
    <p v-if="state !== STATE.ALREADY_CONFIRMED" class="mt-6 mb-0 text-sm">
      <router-link :to="loginRoute" class="inline-block py-1 text-link">
        {{ $t('RESET_PASSWORD.GO_BACK_TO_LOGIN') }}
      </router-link>
    </p>
  </AuthLayout>
</template>
