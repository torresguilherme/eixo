<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import whatsappChannel from 'dashboard/api/channel/whatsappChannel';
import NextButton from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  inboxId: { type: [Number, String], required: true },
  // The code that came with the new channel; without it, one is requested.
  initialQrcode: { type: [String, Object], default: null },
});

const emit = defineEmits(['connected']);

const POLL_INTERVAL = 3000;
const { t } = useI18n();

const readQrcode = payload =>
  typeof payload === 'string'
    ? payload
    : payload?.base64 || payload?.qrcode?.base64 || '';

const qrcode = ref(readQrcode(props.initialQrcode));
const isConnected = ref(false);
const isLoading = ref(false);
let pollTimer = null;

const qrcodeSrc = computed(() => {
  if (!qrcode.value) return '';
  return qrcode.value.startsWith('data:')
    ? qrcode.value
    : `data:image/png;base64,${qrcode.value}`;
});

const stopPolling = () => {
  if (pollTimer) window.clearInterval(pollTimer);
  pollTimer = null;
};

const applyState = state => {
  if (state !== 'open' || isConnected.value) return;
  isConnected.value = true;
  stopPolling();
  emit('connected');
};

const checkState = async () => {
  try {
    const { data } = await whatsappChannel.getEvolutionState(props.inboxId);
    applyState(data.state);
  } catch (error) {
    // Keep polling; a transient error should not abort the pairing flow.
  }
};

const refreshQrcode = async () => {
  isLoading.value = true;
  try {
    const { data } = await whatsappChannel.getEvolutionQrcode(props.inboxId);
    qrcode.value = readQrcode(data.qrcode);
    applyState(data.state);
  } catch (error) {
    qrcode.value = '';
  } finally {
    isLoading.value = false;
  }
};

onMounted(() => {
  if (!qrcode.value) refreshQrcode();
  pollTimer = window.setInterval(checkState, POLL_INTERVAL);
});
onBeforeUnmount(stopPolling);
</script>

<template>
  <div class="flex flex-col items-center w-full gap-4 text-center">
    <div>
      <h3 class="mb-1 text-base font-medium text-n-slate-12">
        {{ t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.TITLE') }}
      </h3>
      <p class="mb-0 text-sm text-pretty text-n-slate-11">
        {{ t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.DESC') }}
      </p>
    </div>
    <div
      v-if="isConnected"
      class="flex flex-col items-center justify-center gap-2 size-64 text-n-teal-11"
    >
      <Icon icon="i-lucide-circle-check" class="size-10" />
      <span class="text-sm">
        {{ t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.CONNECTED') }}
      </span>
    </div>
    <template v-else>
      <!-- The code needs a white background to be read, also in dark mode. -->
      <div
        class="flex items-center justify-center p-4 border rounded-lg border-n-weak size-64"
        :class="{ 'bg-white': qrcodeSrc }"
      >
        <img
          v-if="qrcodeSrc"
          :src="qrcodeSrc"
          :alt="t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.ALT')"
          class="size-full"
        />
        <span v-else class="text-sm text-n-slate-11">
          {{
            isLoading
              ? t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.LOADING')
              : t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.ERROR')
          }}
        </span>
      </div>
      <p class="mb-0 text-xs text-n-slate-11" role="status">
        {{ t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.WAITING') }}
      </p>
      <NextButton
        slate
        faded
        sm
        type="button"
        :label="t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.REFRESH')"
        :is-loading="isLoading"
        @click="refreshQrcode"
      />
    </template>
  </div>
</template>
