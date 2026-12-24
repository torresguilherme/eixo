<script setup>
import { ref, computed, onMounted } from 'vue';
import { required, email } from '@vuelidate/validators';
import { useVuelidate } from '@vuelidate/core';
import { useI18n } from 'vue-i18n';

// components
import AuthLayout from '../../components/Layout/AuthLayout.vue';
import Notice from '../../components/Form/Notice.vue';
import FormInput from '../../components/Form/Input.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  ssoAccountId: { type: String, default: '' },
  authError: {
    type: String,
    default: '',
  },
  target: {
    type: String,
    default: 'web',
  },
  redirectUrl: {
    type: String,
    default: '',
  },
});

const { t } = useI18n();

const credentials = ref({
  email: '',
});

const errorMessage = computed(() =>
  props.authError ? t('LOGIN.SAML.API.ERROR_MESSAGE') : ''
);

const validations = {
  credentials: {
    email: {
      required,
      email,
    },
  },
};

const v$ = useVuelidate(validations, { credentials });

const csrfToken = ref('');
const loginRoute = computed(() => {
  const route = { name: 'login' };
  return props.redirectUrl || props.ssoAccountId
    ? {
        ...route,
        query: {
          redirect_url: props.redirectUrl,
          ...(props.ssoAccountId ? { sso_account_id: props.ssoAccountId } : {}),
        },
      }
    : route;
});

// The form posts to the server, so it only leaves when the address is valid.
const submit = event => {
  v$.value.$touch();
  if (!v$.value.$invalid) return;
  event.preventDefault();
  document.getElementById('email')?.focus();
};

onMounted(() => {
  csrfToken.value =
    document
      .querySelector('meta[name="csrf-token"]')
      ?.getAttribute('content') || '';
});
</script>

<template>
  <AuthLayout
    :title="t('LOGIN.SAML.TITLE')"
    :description="t('LOGIN.SAML.SUBTITLE')"
  >
    <form
      class="flex flex-col gap-5"
      method="POST"
      action="/api/v1/auth/saml_login"
      novalidate
      @submit="submit"
    >
      <FormInput
        v-model="credentials.email"
        name="email"
        type="email"
        autocomplete="username"
        required
        :label="t('LOGIN.SAML.WORK_EMAIL.LABEL')"
        :placeholder="t('LOGIN.EMAIL.PLACEHOLDER')"
        :has-error="v$.credentials.email.$error"
        :error-message="t('LOGIN.EMAIL.ERROR')"
      />
      <input
        type="hidden"
        class="h-0"
        name="authenticity_token"
        :value="csrfToken"
      />
      <input type="hidden" class="h-0" name="target" :value="target" />
      <input
        v-if="redirectUrl"
        type="hidden"
        class="h-0"
        name="redirect_url"
        :value="redirectUrl"
      />
      <input
        v-if="ssoAccountId"
        type="hidden"
        name="sso_account_id"
        :value="ssoAccountId"
      />
      <Notice :message="errorMessage" />
      <NextButton
        lg
        type="submit"
        class="w-full"
        :label="t('LOGIN.SAML.SUBMIT')"
      />
    </form>
    <p class="mt-6 mb-0 text-sm">
      <router-link :to="loginRoute" class="inline-block py-1 text-link">
        {{ t('LOGIN.SAML.BACK_TO_LOGIN') }}
      </router-link>
    </p>
  </AuthLayout>
</template>
