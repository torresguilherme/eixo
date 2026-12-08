<script setup>
import { computed, onBeforeUnmount, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useVuelidate } from '@vuelidate/core';
import { required } from '@vuelidate/validators';
import { useStore } from 'vuex';
import { useAlert } from 'dashboard/composables';
import whatsappChannel from 'dashboard/api/channel/whatsappChannel';
import { isPhoneE164OrEmpty, shouldBeUrl } from 'shared/helpers/Validators';
import NextButton from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import ChannelSetupGuide from './ChannelSetupGuide.vue';
import router from '../../../../index';

const { t } = useI18n();
const store = useStore();

const inboxName = ref('');
const phoneNumber = ref('');
const apiUrl = ref('');
const apiKey = ref('');

const inboxId = ref(null);
const qrcode = ref('');
const connectionState = ref('');
const isPolling = ref(false);
let pollTimer = null;

const rules = {
  inboxName: { required },
  phoneNumber: { required, isPhoneE164OrEmpty },
  // Accepts any http(s) URL, including Docker service names like
  // `http://evolution-api:8080` that the stricter `url` validator rejects.
  apiUrl: { required, shouldBeUrl },
  apiKey: { required },
};

const v$ = useVuelidate(rules, { inboxName, phoneNumber, apiUrl, apiKey });

const uiFlags = computed(() => store.getters['inboxes/getUIFlags']);

const qrcodeSrc = computed(() => {
  if (!qrcode.value) return '';
  return qrcode.value.startsWith('data:')
    ? qrcode.value
    : `data:image/png;base64,${qrcode.value}`;
});

const isConnected = computed(() => connectionState.value === 'open');
const showQrcode = computed(() => Boolean(inboxId.value));

const applyQrcode = payload => {
  if (typeof payload === 'string') {
    qrcode.value = payload;
    return;
  }
  qrcode.value = payload?.base64 || payload?.qrcode?.base64 || '';
};

const stopPolling = () => {
  if (pollTimer) window.clearInterval(pollTimer);
  pollTimer = null;
  isPolling.value = false;
};

const finishSetup = () => {
  stopPolling();
  router.replace({
    name: 'settings_inboxes_add_agents',
    params: { page: 'new', inbox_id: inboxId.value },
  });
};

const checkState = async () => {
  try {
    const { data } = await whatsappChannel.getEvolutionState(inboxId.value);
    connectionState.value = data.state;
    if (isConnected.value) finishSetup();
  } catch (error) {
    // Keep polling; a transient error should not abort the pairing flow.
  }
};

const startPolling = () => {
  if (isPolling.value) return;
  isPolling.value = true;
  pollTimer = window.setInterval(checkState, 3000);
};

const refreshQrcode = async () => {
  try {
    const { data } = await whatsappChannel.getEvolutionQrcode(inboxId.value);
    applyQrcode(data.qrcode);
    connectionState.value = data.state || connectionState.value;
    if (isConnected.value) finishSetup();
  } catch (error) {
    useAlert(t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.ERROR'));
  }
};

const createChannel = async () => {
  v$.value.$touch();
  if (v$.value.$invalid) return;

  try {
    const response = await store.dispatch('inboxes/createEvolutionChannel', {
      inbox_name: inboxName.value?.trim(),
      phone_number: phoneNumber.value,
      api_url: apiUrl.value,
      api_key: apiKey.value,
    });

    inboxId.value = response.inbox_id;
    applyQrcode(response.qrcode);
    startPolling();
  } catch (error) {
    useAlert(
      error.message || t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.ERROR_MESSAGE')
    );
  }
};

onBeforeUnmount(stopPolling);
</script>

<template>
  <form class="flex flex-wrap flex-col mx-0" @submit.prevent="createChannel()">
    <template v-if="!showQrcode">
      <ChannelSetupGuide
        namespace="INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.GUIDE"
        :step-count="4"
        :link-label="$t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.GUIDE.LINK')"
        link-href="https://github.com/EvolutionAPI/evolution-api"
      />
      <div class="flex-shrink-0 flex-grow-0">
        <label :class="{ error: v$.inboxName.$error }">
          {{ $t('INBOX_MGMT.ADD.WHATSAPP.INBOX_NAME.LABEL') }}
          <input
            v-model="inboxName"
            type="text"
            :placeholder="$t('INBOX_MGMT.ADD.WHATSAPP.INBOX_NAME.PLACEHOLDER')"
            @blur="v$.inboxName.$touch"
          />
          <span v-if="v$.inboxName.$error" class="message">
            {{ $t('INBOX_MGMT.ADD.WHATSAPP.INBOX_NAME.ERROR') }}
          </span>
        </label>
      </div>

      <div class="flex-shrink-0 flex-grow-0">
        <label :class="{ error: v$.phoneNumber.$error }">
          {{ $t('INBOX_MGMT.ADD.WHATSAPP.PHONE_NUMBER.LABEL') }}
          <input
            v-model="phoneNumber"
            type="text"
            :placeholder="
              $t('INBOX_MGMT.ADD.WHATSAPP.PHONE_NUMBER.PLACEHOLDER')
            "
            @blur="v$.phoneNumber.$touch"
          />
          <span v-if="v$.phoneNumber.$error" class="message">
            {{ $t('INBOX_MGMT.ADD.WHATSAPP.PHONE_NUMBER.ERROR') }}
          </span>
        </label>
      </div>

      <div class="flex-shrink-0 flex-grow-0">
        <label :class="{ error: v$.apiUrl.$error }">
          {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.API_URL.LABEL') }}
          <input
            v-model="apiUrl"
            type="text"
            :placeholder="
              $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.API_URL.PLACEHOLDER')
            "
            @blur="v$.apiUrl.$touch"
          />
          <span v-if="v$.apiUrl.$error" class="message">
            {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.API_URL.ERROR') }}
          </span>
        </label>
      </div>

      <div class="flex-shrink-0 flex-grow-0">
        <label :class="{ error: v$.apiKey.$error }">
          {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.API_KEY.LABEL') }}
          <input
            v-model="apiKey"
            type="text"
            :placeholder="
              $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.API_KEY.PLACEHOLDER')
            "
            @blur="v$.apiKey.$touch"
          />
          <span v-if="v$.apiKey.$error" class="message">
            {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.API_KEY.ERROR') }}
          </span>
        </label>
      </div>

      <div class="w-full">
        <NextButton
          type="submit"
          :label="$t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.SUBMIT')"
          :is-loading="uiFlags.isCreating"
        />
      </div>
    </template>

    <template v-else>
      <div class="flex flex-col items-center w-full text-center">
        <h3 class="mb-2 text-base font-medium text-n-slate-12">
          {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.TITLE') }}
        </h3>
        <p class="mb-6 text-sm text-n-slate-11">
          {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.DESC') }}
        </p>

        <div
          v-if="!isConnected"
          class="flex items-center justify-center p-4 bg-white border rounded-lg border-n-weak size-64"
        >
          <img
            v-if="qrcodeSrc"
            :src="qrcodeSrc"
            alt="Evolution WhatsApp QR code"
            class="size-full"
          />
          <span v-else class="text-sm text-n-slate-11">
            {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.ERROR') }}
          </span>
        </div>

        <div
          v-else
          class="flex flex-col items-center gap-2 p-6 text-n-brand size-64"
        >
          <Icon icon="i-lucide-circle-check" class="size-12" />
          <span class="text-sm">
            {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.CONNECTED') }}
          </span>
        </div>

        <p v-if="!isConnected" class="mt-4 text-xs text-n-slate-10">
          {{ $t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.WAITING') }}
        </p>

        <div class="flex gap-3 mt-6">
          <NextButton
            :label="$t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.REFRESH')"
            variant="faded"
            @click.prevent="refreshQrcode"
          />
          <NextButton
            :label="$t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.CONTINUE')"
            @click.prevent="finishSetup"
          />
        </div>
      </div>
    </template>
  </form>
</template>
