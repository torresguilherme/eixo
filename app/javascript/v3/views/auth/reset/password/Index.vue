<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useVuelidate } from '@vuelidate/core';
import { required, email } from '@vuelidate/validators';
import { useBranding } from 'shared/composables/useBranding';
import { resetPassword } from '../../../../api/auth';
import { AUTH_FAILURE, authFailure } from '../../../../helpers/authErrors';
import AuthLayout from '../../../../components/Layout/AuthLayout.vue';
import FormInput from '../../../../components/Form/Input.vue';
import Notice from '../../../../components/Form/Notice.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  redirectUrl: { type: String, default: '' },
  ssoAccountId: { type: String, default: '' },
});

const { t } = useI18n();
const { replaceInstallationName } = useBranding();

const credentials = ref({ email: '' });
const isLoading = ref(false);
const errorMessage = ref('');
const sentTo = ref('');

const v$ = useVuelidate(
  { credentials: { email: { required, email } } },
  { credentials }
);

const loginRoute = computed(() => {
  const route = { name: 'login' };
  if (!props.redirectUrl) return route;
  return {
    ...route,
    query: {
      redirect_url: props.redirectUrl,
      ...(props.ssoAccountId ? { sso_account_id: props.ssoAccountId } : {}),
    },
  };
});

const submit = async () => {
  if (isLoading.value) return;
  errorMessage.value = '';
  v$.value.$touch();
  if (v$.value.$invalid) {
    document.getElementById('email_address')?.focus();
    return;
  }

  isLoading.value = true;
  try {
    await resetPassword({
      email: credentials.value.email,
      redirectUrl: props.redirectUrl,
      ssoAccountId: props.ssoAccountId,
    });
    // The same answer whether or not the address has an account.
    sentTo.value = credentials.value.email;
  } catch (error) {
    errorMessage.value =
      authFailure(error) === AUTH_FAILURE.RATE_LIMIT
        ? t('LOGIN.API.RATE_LIMIT')
        : t('RESET_PASSWORD.API.ERROR_MESSAGE');
  } finally {
    isLoading.value = false;
  }
};
</script>

<template>
  <AuthLayout
    :title="
      sentTo ? $t('RESET_PASSWORD.SENT.TITLE') : $t('RESET_PASSWORD.TITLE')
    "
    :description="
      sentTo
        ? $t('RESET_PASSWORD.SENT.DESCRIPTION', { email: sentTo })
        : replaceInstallationName($t('RESET_PASSWORD.DESCRIPTION'))
    "
  >
    <form
      v-if="!sentTo"
      class="flex flex-col gap-5"
      novalidate
      @submit.prevent="submit"
    >
      <FormInput
        v-model="credentials.email"
        name="email_address"
        type="email"
        autocomplete="username"
        required
        :label="$t('RESET_PASSWORD.EMAIL.LABEL')"
        :placeholder="$t('RESET_PASSWORD.EMAIL.PLACEHOLDER')"
        :has-error="v$.credentials.email.$error"
        :error-message="$t('RESET_PASSWORD.EMAIL.ERROR')"
      />
      <Notice :message="errorMessage" />
      <NextButton
        lg
        type="submit"
        data-testid="submit_button"
        class="w-full"
        :label="$t('RESET_PASSWORD.SUBMIT')"
        :disabled="isLoading"
        :is-loading="isLoading"
      />
    </form>
    <p v-else class="m-0 text-sm leading-6 text-n-slate-11" role="status">
      {{ $t('RESET_PASSWORD.SENT.HELP') }}
      <button
        type="button"
        class="p-0 font-medium underline underline-offset-4 text-n-slate-12"
        @click="sentTo = ''"
      >
        {{ $t('RESET_PASSWORD.SENT.TRY_ANOTHER') }}
      </button>
    </p>
    <p class="mt-6 mb-0 text-sm">
      <router-link :to="loginRoute" class="inline-block py-1 text-link">
        {{ $t('RESET_PASSWORD.GO_BACK_TO_LOGIN') }}
      </router-link>
    </p>
  </AuthLayout>
</template>
