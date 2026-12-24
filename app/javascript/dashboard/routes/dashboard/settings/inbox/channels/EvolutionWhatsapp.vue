<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useVuelidate } from '@vuelidate/core';
import { required, sameAs } from '@vuelidate/validators';
import { useStore } from 'vuex';
import { useAlert } from 'dashboard/composables';
import NextButton from 'dashboard/components-next/button/Button.vue';
import ConnectionKind from '../whatsapp/ConnectionKind.vue';
import QrcodePairing from '../whatsapp/QrcodePairing.vue';
import SafetyGuideDialog from '../whatsapp/SafetyGuideDialog.vue';
import router from '../../../../index';

const { t } = useI18n();
const store = useStore();

const inboxName = ref('');
const riskAcknowledged = ref(false);
const inboxId = ref(null);
const qrcode = ref(null);
const guideRef = ref(null);

const v$ = useVuelidate(
  {
    inboxName: { required },
    riskAcknowledged: { sameAs: sameAs(true) },
  },
  { inboxName, riskAcknowledged }
);

const uiFlags = computed(() => store.getters['inboxes/getUIFlags']);

const risks = computed(() => [
  t('WHATSAPP_CONNECTION.RISKS.BLOCK'),
  t('WHATSAPP_CONNECTION.RISKS.INSTABILITY'),
  t('WHATSAPP_CONNECTION.RISKS.TERMS'),
  t('WHATSAPP_CONNECTION.RISKS.PRIVACY'),
]);

const finishSetup = () =>
  router.replace({
    name: 'settings_inboxes_add_agents',
    params: { page: 'new', inbox_id: inboxId.value },
  });

const createChannel = async () => {
  v$.value.$touch();
  if (v$.value.$invalid) return;

  try {
    const response = await store.dispatch('inboxes/createEvolutionChannel', {
      inbox_name: inboxName.value?.trim(),
      risk_acknowledged: riskAcknowledged.value,
    });
    qrcode.value = response.qrcode;
    inboxId.value = response.inbox_id;
  } catch (error) {
    useAlert(
      error.message || t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.ERROR_MESSAGE')
    );
  }
};
</script>

<template>
  <form
    v-if="!inboxId"
    class="flex flex-col max-w-2xl gap-6 mx-0"
    @submit.prevent="createChannel"
  >
    <section
      class="flex flex-col items-start gap-3 text-sm leading-6 text-n-slate-11"
    >
      <div class="flex flex-wrap items-center gap-2">
        <h2 class="m-0 text-base font-medium text-n-slate-12">
          {{ t('INBOX_MGMT.ADD.WHATSAPP.PROVIDERS.EVOLUTION') }}
        </h2>
        <ConnectionKind kind="unofficial" />
      </div>
      <p class="m-0 text-pretty">
        {{ t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.WARNING') }}
      </p>
      <ul class="flex flex-col gap-1 m-0 list-disc ps-5">
        <li v-for="risk in risks" :key="risk">{{ risk }}</li>
      </ul>
      <p class="m-0 text-pretty text-n-slate-12">
        {{ t('WHATSAPP_CONNECTION.RECOMMENDATION') }}
      </p>
      <NextButton
        link
        sm
        type="button"
        :label="t('WHATSAPP_GUIDE.OPEN')"
        @click="guideRef.open()"
      />
    </section>

    <label class="m-0" :class="{ error: v$.inboxName.$error }">
      {{ t('INBOX_MGMT.ADD.WHATSAPP.INBOX_NAME.LABEL') }}
      <input
        v-model="inboxName"
        type="text"
        class="!mb-0"
        :placeholder="t('INBOX_MGMT.ADD.WHATSAPP.INBOX_NAME.PLACEHOLDER')"
        @blur="v$.inboxName.$touch"
      />
      <span v-if="v$.inboxName.$error" class="message">
        {{ t('INBOX_MGMT.ADD.WHATSAPP.INBOX_NAME.ERROR') }}
      </span>
    </label>

    <div>
      <label class="flex items-start gap-2.5 m-0 text-sm leading-5">
        <input
          v-model="riskAcknowledged"
          type="checkbox"
          class="flex-none !m-0 !mt-0.5"
          data-testid="risk_acknowledged"
          :aria-invalid="v$.riskAcknowledged.$error || undefined"
        />
        <span class="text-n-slate-12">
          {{ t('WHATSAPP_CONNECTION.ACKNOWLEDGE') }}
        </span>
      </label>
      <p
        v-if="v$.riskAcknowledged.$error"
        class="mt-1.5 mb-0 text-sm text-n-ruby-11"
        role="alert"
      >
        {{ t('WHATSAPP_CONNECTION.ACKNOWLEDGE_ERROR') }}
      </p>
    </div>

    <div>
      <NextButton
        type="submit"
        :label="t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.SUBMIT')"
        :is-loading="uiFlags.isCreating"
      />
    </div>
    <SafetyGuideDialog ref="guideRef" />
  </form>

  <div v-else class="flex flex-col items-center gap-4">
    <QrcodePairing
      :inbox-id="inboxId"
      :initial-qrcode="qrcode"
      @connected="finishSetup"
    />
    <NextButton
      type="button"
      :label="t('INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.QRCODE.CONTINUE')"
      @click="finishSetup"
    />
  </div>
</template>
