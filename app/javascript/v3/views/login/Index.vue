<script>
// utils and composables
import { login } from '../../api/auth';
import { mapGetters } from 'vuex';
import { required, email } from '@vuelidate/validators';
import { useVuelidate } from '@vuelidate/core';
import { SESSION_STORAGE_KEYS } from 'dashboard/constants/sessionStorage';
import SessionStorage from 'shared/helpers/sessionStorage';
import { useBranding } from 'shared/composables/useBranding';
import AnalyticsHelper from 'dashboard/helper/AnalyticsHelper';
import { SESSION_EVENTS } from 'dashboard/helper/AnalyticsHelper/events';
import { getLoginRedirectURL, getSignupRoute } from 'v3/helpers/AuthHelper';
import { AUTH_FAILURE, authFailure } from 'v3/helpers/authErrors';
import { HOSTED_DEMO_LINKS } from 'shared/constants/hostedDemo';

// components
import AuthLayout from '../../components/Layout/AuthLayout.vue';
import Notice from '../../components/Form/Notice.vue';
import SimpleDivider from '../../components/Divider/SimpleDivider.vue';
import FormInput from '../../components/Form/Input.vue';
import GoogleOAuthButton from '../../components/GoogleOauth/Button.vue';
import Spinner from 'shared/components/Spinner.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import MfaVerification from 'dashboard/components/auth/MfaVerification.vue';
import MfaEnforcedSetup from 'dashboard/components/auth/MfaEnforcedSetup.vue';
import SessionLimitOverlay from 'dashboard/components/auth/SessionLimitOverlay.vue';

const ERROR_MESSAGES = {
  'no-account-found': 'LOGIN.OAUTH.NO_ACCOUNT_FOUND',
  'business-account-only': 'LOGIN.OAUTH.BUSINESS_ACCOUNTS_ONLY',
  'shopify-installation-failed': 'LOGIN.OAUTH.SHOPIFY_INSTALLATION_FAILED',
  'saml-authentication-failed': 'LOGIN.SAML.API.ERROR_MESSAGE',
  'saml-not-enabled': 'LOGIN.SAML.API.ERROR_MESSAGE',
};

const IMPERSONATION_URL_SEARCH_KEY = 'impersonation';
const USER_NOT_CONFIRMED_ERROR_CODE = 'user_not_confirmed';

export default {
  components: {
    AuthLayout,
    Notice,
    FormInput,
    GoogleOAuthButton,
    Spinner,
    NextButton,
    SimpleDivider,
    MfaVerification,
    MfaEnforcedSetup,
    SessionLimitOverlay,
    Icon,
  },
  props: {
    ssoAuthToken: { type: String, default: '' },
    ssoAccountId: { type: String, default: '' },
    ssoConversationId: { type: String, default: '' },
    email: { type: String, default: '' },
    authError: { type: String, default: '' },
    redirectUrl: { type: String, default: '' },
  },
  setup() {
    const { replaceInstallationName } = useBranding();
    return {
      replaceInstallationName,
      v$: useVuelidate(),
      hostedDemoLinks: HOSTED_DEMO_LINKS,
    };
  },
  data() {
    return {
      // We need to initialize the component with any
      // properties that will be used in it
      credentials: {
        email: '',
        password: '',
      },
      loginApi: {
        message: '',
        showLoading: false,
        hasErrored: false,
      },
      error: '',
      mfaRequired: false,
      mfaToken: null,
      mfaSetupRequired: false,
      mfaSetupToken: null,
      mfaProvisioningUrl: null,
      mfaSecret: null,
      verificationChannel: null,
      sessionsLimitReached: false,
      limitedSessions: [],
    };
  },
  validations() {
    return {
      credentials: {
        password: {
          required,
        },
        email: {
          required,
          email,
        },
      },
    };
  },
  computed: {
    ...mapGetters({ globalConfig: 'globalConfig/get' }),
    isChallenge() {
      return (
        this.sessionsLimitReached || this.mfaRequired || this.mfaSetupRequired
      );
    },
    allowedLoginMethods() {
      return window.chatwootConfig.allowedLoginMethods || ['email'];
    },
    showGoogleOAuth() {
      return (
        this.allowedLoginMethods.includes('google_oauth') &&
        Boolean(window.chatwootConfig.googleOAuthClientId)
      );
    },
    showSignupLink() {
      return (
        window.chatwootConfig.signupEnabled === 'true' ||
        Boolean(this.signupRoute.query?.shopify_pending_install)
      );
    },
    isHostedDemo() {
      return window.chatwootConfig.hostedDemoEnabled === true;
    },
    showHostedDemoSignup() {
      return (
        window.chatwootConfig.hostedDemoSignupEnabled === true &&
        !this.signupRoute.query?.shopify_pending_install
      );
    },
    signupRoute() {
      return getSignupRoute(this.redirectUrl);
    },
    resetPasswordRoute() {
      const route = { name: 'auth_reset_password' };
      return this.redirectUrl
        ? {
            ...route,
            query: {
              redirect_url: this.redirectUrl,
              ...(this.ssoAccountId
                ? { sso_account_id: this.ssoAccountId }
                : {}),
            },
          }
        : route;
    },
    showSamlLogin() {
      return this.allowedLoginMethods.includes('saml');
    },
    samlLoginRoute() {
      const route = { name: 'sso_login' };
      return this.redirectUrl || this.ssoAccountId
        ? {
            ...route,
            query: {
              redirect_url: this.redirectUrl,
              ...(this.ssoAccountId
                ? { sso_account_id: this.ssoAccountId }
                : {}),
            },
          }
        : route;
    },
  },
  created() {
    if (this.ssoAuthToken) {
      this.submitLogin();
    }
  },
  mounted() {
    if (this.authError) {
      const messageKey = ERROR_MESSAGES[this.authError] ?? 'LOGIN.API.UNAUTH';
      this.showError(this.getTranslatedMessage(messageKey));
      // A reload should not repeat an error that is already gone.
      const { query } = this.$route;
      this.$router.replace({ query: { ...query, error: undefined } });
    }
  },
  methods: {
    getTranslatedMessage(key) {
      // Avoid dynamic key warning by handling each case explicitly
      switch (key) {
        case 'LOGIN.OAUTH.NO_ACCOUNT_FOUND':
          return this.$t('LOGIN.OAUTH.NO_ACCOUNT_FOUND');
        case 'LOGIN.OAUTH.BUSINESS_ACCOUNTS_ONLY':
          return this.$t('LOGIN.OAUTH.BUSINESS_ACCOUNTS_ONLY');
        case 'LOGIN.OAUTH.SHOPIFY_INSTALLATION_FAILED':
          return this.$t('LOGIN.OAUTH.SHOPIFY_INSTALLATION_FAILED');
        case 'LOGIN.SAML.API.ERROR_MESSAGE':
          return this.$t('LOGIN.SAML.API.ERROR_MESSAGE');
        case 'LOGIN.API.UNAUTH':
        default:
          return this.$t('LOGIN.API.UNAUTH');
      }
    },
    showError(message) {
      this.loginApi.showLoading = false;
      this.loginApi.hasErrored = true;
      this.loginApi.message = message;
    },
    showLoginFailure(error) {
      const failure = authFailure(error);
      if (failure === AUTH_FAILURE.CONNECTION) {
        this.showError(this.$t('LOGIN.API.ERROR_MESSAGE'));
      } else if (failure === AUTH_FAILURE.RATE_LIMIT) {
        this.showError(this.$t('LOGIN.API.RATE_LIMIT'));
      } else {
        this.showError(this.$t('LOGIN.API.UNAUTH'));
        this.$nextTick(() => document.getElementById('password')?.focus());
      }
    },
    handleImpersonation() {
      // Detects impersonation mode via URL and sets a session flag to prevent user settings changes during impersonation.
      const urlParams = new URLSearchParams(window.location.search);
      const impersonation = urlParams.get(IMPERSONATION_URL_SEARCH_KEY);
      if (impersonation) {
        SessionStorage.set(SESSION_STORAGE_KEYS.IMPERSONATION_USER, true);
      }
    },
    submitLogin() {
      this.loginApi.hasErrored = false;
      this.loginApi.showLoading = true;

      const credentials = {
        email: this.email
          ? decodeURIComponent(this.email)
          : this.credentials.email,
        password: this.credentials.password,
        sso_auth_token: this.ssoAuthToken,
        ssoAccountId: this.ssoAccountId,
        ssoConversationId: this.ssoConversationId,
        redirectUrl: this.redirectUrl,
      };

      login(credentials)
        .then(result => {
          // Check if MFA is required
          if (result?.mfaRequired) {
            this.loginApi.showLoading = false;
            this.mfaRequired = true;
            this.mfaToken = result.mfaToken;
            this.verificationChannel = result.verificationChannel || null;
            return;
          }

          // Check if the account enforces MFA and setup is pending
          if (result?.mfaSetupRequired) {
            this.loginApi.showLoading = false;
            this.mfaSetupRequired = true;
            this.mfaSetupToken = result.mfaSetupToken;
            this.mfaProvisioningUrl = result.provisioningUrl;
            this.mfaSecret = result.secret;
            return;
          }

          // Check if sessions limit reached
          if (result?.sessionsLimitReached) {
            this.loginApi.showLoading = false;
            this.sessionsLimitReached = true;
            this.limitedSessions = result.sessions;
            AnalyticsHelper.track(SESSION_EVENTS.LIMIT_HIT);
            return;
          }

          // Still loading on purpose: the browser is already on its way to the dashboard.
          this.handleImpersonation();
        })
        .catch(response => {
          if (response?.errorCode === USER_NOT_CONFIRMED_ERROR_CODE) {
            this.loginApi.showLoading = false;
            this.$router.push({
              name: 'auth_verify_email',
              state: {
                email: credentials.email,
                redirectUrl: this.redirectUrl,
              },
            });
            return;
          }

          // Reset URL Params if the authentication is invalid
          if (this.email) {
            window.location = '/app/login';
          }
          this.showLoginFailure(response);
        });
    },
    submitFormLogin() {
      if (this.loginApi.showLoading) return;
      this.loginApi.message = '';
      this.v$.$touch();
      if (this.v$.$invalid) {
        const field = this.v$.credentials.email.$invalid
          ? 'email_address'
          : 'password';
        document.getElementById(field)?.focus();
        return;
      }

      this.submitLogin();
    },
    handleMfaVerified(user) {
      // Continue with the requested Shopify, account, or conversation destination.
      this.handleImpersonation();
      window.location = getLoginRedirectURL({
        ssoAccountId: this.ssoAccountId,
        ssoConversationId: this.ssoConversationId,
        redirectUrl: this.redirectUrl,
        user,
      });
    },
    handleMfaCancel() {
      // User cancelled MFA, reset state
      this.mfaRequired = false;
      this.mfaToken = null;
      this.verificationChannel = null;
      this.credentials.password = '';
    },
    // Device verification passed but the account still requires enrolment;
    // swap the challenge screen for the setup wizard.
    handleMfaSetupRequired(data) {
      this.mfaRequired = false;
      this.mfaToken = null;
      this.verificationChannel = null;
      this.mfaSetupRequired = true;
      this.mfaSetupToken = data.mfa_setup_token;
      this.mfaProvisioningUrl = data.provisioning_url;
      this.mfaSecret = data.secret;
    },
    handleMfaSetupVerified(data) {
      this.handleImpersonation();
      window.location = getLoginRedirectURL({
        ssoAccountId: this.ssoAccountId,
        ssoConversationId: this.ssoConversationId,
        redirectUrl: this.redirectUrl,
        user: data?.data,
      });
    },
    handleMfaSetupCancel() {
      this.mfaSetupRequired = false;
      this.mfaSetupToken = null;
      this.mfaProvisioningUrl = null;
      this.mfaSecret = null;
      this.credentials.password = '';
    },
    retryLoginWithParams(extraParams) {
      const credentials = {
        email: this.email
          ? decodeURIComponent(this.email)
          : this.credentials.email,
        password: this.credentials.password,
        sso_auth_token: this.ssoAuthToken,
        ssoAccountId: this.ssoAccountId,
        ssoConversationId: this.ssoConversationId,
        redirectUrl: this.redirectUrl,
        ...extraParams,
      };

      this.sessionsLimitReached = false;
      this.limitedSessions = [];
      this.loginApi.showLoading = true;
      login(credentials)
        .then(result => {
          if (result?.mfaRequired) {
            this.loginApi.showLoading = false;
            this.mfaRequired = true;
            this.mfaToken = result.mfaToken;
            this.verificationChannel = result.verificationChannel || null;
            return;
          }
          if (result?.sessionsLimitReached) {
            this.loginApi.showLoading = false;
            this.sessionsLimitReached = true;
            this.limitedSessions = result.sessions;
            AnalyticsHelper.track(SESSION_EVENTS.LIMIT_HIT);
            return;
          }
          // Still loading on purpose: the browser is already on its way to the dashboard.
          this.handleImpersonation();
        })
        .catch(error => this.showLoginFailure(error));
    },
    handleSessionRevoke(sessionId) {
      this.retryLoginWithParams({ revoke_session_id: sessionId });
    },
    handleSessionRevokeAll() {
      this.retryLoginWithParams({ revoke_all_sessions: true });
    },
    handleSessionLimitCancel() {
      this.sessionsLimitReached = false;
      this.limitedSessions = [];
      this.credentials.password = '';
    },
  },
};
</script>

<template>
  <AuthLayout
    :title="
      isChallenge
        ? ''
        : isHostedDemo
          ? $t('HOSTED_DEMO.LOGIN.TITLE')
          : replaceInstallationName($t('LOGIN.TITLE'))
    "
  >
    <SessionLimitOverlay
      v-if="sessionsLimitReached"
      :sessions="limitedSessions"
      @revoke="handleSessionRevoke"
      @revoke-all="handleSessionRevokeAll"
      @cancel="handleSessionLimitCancel"
    />
    <MfaVerification
      v-else-if="mfaRequired"
      :mfa-token="mfaToken"
      :verification-channel="verificationChannel"
      @verified="handleMfaVerified"
      @setup-required="handleMfaSetupRequired"
      @cancel="handleMfaCancel"
    />
    <MfaEnforcedSetup
      v-else-if="mfaSetupRequired"
      :mfa-setup-token="mfaSetupToken"
      :provisioning-url="mfaProvisioningUrl"
      :secret="mfaSecret"
      @verified="handleMfaSetupVerified"
      @cancel="handleMfaSetupCancel"
    />
    <div v-else-if="email" class="flex py-6">
      <Spinner color-scheme="primary" size="" />
    </div>
    <template v-else>
      <div
        v-if="showGoogleOAuth || showSamlLogin"
        class="flex flex-col gap-3 mb-2"
      >
        <GoogleOAuthButton
          v-if="showGoogleOAuth"
          :redirect-url="redirectUrl"
          :sso-account-id="ssoAccountId"
        />
        <router-link
          v-if="showSamlLogin"
          :to="samlLoginRoute"
          class="inline-flex items-center justify-center w-full h-11 gap-2 px-4 text-sm font-medium border rounded-lg border-n-strong text-n-slate-12 hover:bg-n-alpha-1"
        >
          <Icon icon="i-lucide-lock-keyhole" class="size-4 text-n-slate-11" />
          {{ $t('LOGIN.SAML.LABEL') }}
        </router-link>
        <SimpleDivider :label="$t('COMMON.OR')" bg="bg-n-surface-1" />
      </div>
      <form
        class="flex flex-col gap-5"
        :aria-busy="loginApi.showLoading"
        novalidate
        @submit.prevent="submitFormLogin"
      >
        <FormInput
          v-model="credentials.email"
          name="email_address"
          type="email"
          autocomplete="username"
          data-testid="email_input"
          required
          :label="$t('LOGIN.EMAIL.LABEL')"
          :placeholder="$t('LOGIN.EMAIL.PLACEHOLDER')"
          :has-error="v$.credentials.email.$error"
          :error-message="$t('LOGIN.EMAIL.ERROR')"
        />
        <FormInput
          v-model="credentials.password"
          type="password"
          name="password"
          autocomplete="current-password"
          data-testid="password_input"
          required
          :label="$t('LOGIN.PASSWORD.LABEL')"
          :has-error="v$.credentials.password.$error"
          :error-message="$t('LOGIN.PASSWORD.ERROR')"
        />
        <Notice :message="loginApi.message" />
        <NextButton
          lg
          type="submit"
          data-testid="submit_button"
          class="w-full"
          :label="$t('LOGIN.SUBMIT')"
          :disabled="loginApi.showLoading"
          :is-loading="loginApi.showLoading"
        />
      </form>
      <div class="flex flex-wrap justify-between mt-5 text-sm gap-x-6 gap-y-2">
        <router-link
          v-if="!globalConfig.disableUserProfileUpdate"
          :to="resetPasswordRoute"
          class="inline-block py-1 text-link"
        >
          {{ $t('LOGIN.FORGOT_PASSWORD') }}
        </router-link>
        <router-link
          v-if="showSignupLink && !showHostedDemoSignup"
          :to="signupRoute"
          class="inline-block py-1 text-link"
        >
          {{ $t('LOGIN.CREATE_NEW_ACCOUNT') }}
        </router-link>
      </div>
      <router-link
        v-if="showHostedDemoSignup"
        :to="signupRoute"
        class="mt-5 flex min-h-11 items-center justify-center rounded-lg border border-n-weak px-4 py-2 text-center text-sm font-semibold text-n-slate-12 hover:bg-n-alpha-2"
      >
        {{ $t('HOSTED_DEMO.SIGNUP.TITLE') }}
      </router-link>
      <div
        v-if="isHostedDemo"
        class="mt-5 flex flex-wrap gap-x-4 gap-y-2 border-t border-n-weak pt-4 text-xs"
      >
        <a class="text-link" :href="hostedDemoLinks.install">
          {{ $t('HOSTED_DEMO.LINKS.INSTALL') }}
        </a>
        <a class="text-link" :href="hostedDemoLinks.privacy">
          {{ $t('HOSTED_DEMO.LINKS.PRIVACY') }}
        </a>
        <a class="text-link" :href="hostedDemoLinks.docs">
          {{ $t('HOSTED_DEMO.LINKS.DOCS') }}
        </a>
        <a class="text-link" :href="hostedDemoLinks.github">
          {{ $t('HOSTED_DEMO.LINKS.GITHUB') }}
        </a>
      </div>
    </template>
  </AuthLayout>
</template>
