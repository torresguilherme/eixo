<script>
export default {
  props: {
    ssoAccountId: { type: String, default: '' },
    redirectUrl: {
      type: String,
      default: '',
    },
  },
  methods: {
    getGoogleAuthUrl() {
      // Ideally a request to /auth/google_oauth2 should be made
      // Creating the URL manually because the devise-token-auth with
      // omniauth has a standing issue on redirecting the post request
      // https://github.com/lynndylanhurley/devise_token_auth/issues/1466
      const baseUrl = 'https://accounts.google.com/o/oauth2/auth';
      const clientId = window.chatwootConfig.googleOAuthClientId;
      const redirectUri = window.chatwootConfig.googleOAuthCallbackUrl;
      const responseType = 'code';
      const scope = 'email profile';

      // Build the query string
      const query = {
        client_id: clientId,
        redirect_uri: redirectUri,
        response_type: responseType,
        scope: scope,
      };
      if (this.redirectUrl) {
        query.state = this.redirectUrl;
      }
      if (this.ssoAccountId) {
        query.state = JSON.stringify({
          redirect_url: this.redirectUrl,
          sso_account_id: this.ssoAccountId,
        });
      }
      const queryString = new URLSearchParams(query).toString();

      // Construct the full URL
      return `${baseUrl}?${queryString}`;
    },
  },
};
</script>

<!-- eslint-disable vue/no-unused-refs -->
<!-- Added ref for writing specs -->
<template>
  <div class="flex flex-col">
    <a
      :href="getGoogleAuthUrl()"
      class="inline-flex items-center justify-center w-full h-11 gap-2 px-4 text-sm font-medium border rounded-lg border-n-strong text-n-slate-12 hover:bg-n-alpha-1"
    >
      <span class="i-logos-google-icon size-4" aria-hidden="true" />
      <span>
        {{ $t('LOGIN.OAUTH.GOOGLE_LOGIN') }}
      </span>
    </a>
  </div>
</template>
