<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import OutreachAPI from 'dashboard/api/outreach';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import ConnectionKind from '../whatsapp/ConnectionKind.vue';
import QrcodePairing from '../whatsapp/QrcodePairing.vue';
import SafetyGuideDialog from '../whatsapp/SafetyGuideDialog.vue';
import SendingControls from '../whatsapp/SendingControls.vue';

const props = defineProps({
  inbox: { type: Object, required: true },
});

const { t, locale } = useI18n();

const overview = ref(null);
const hasError = ref(false);
const busy = ref('');
const isPairing = ref(false);
const guideRef = ref(null);

const connection = computed(() => overview.value.connection);
const policy = computed(() => overview.value.policy);
const isUnofficial = computed(() => connection.value.kind === 'unofficial');

const STATE_KEYS = {
  connected: 'CONNECTED',
  disconnected: 'DISCONNECTED',
  auth_required: 'AUTH_REQUIRED',
  unstable: 'UNSTABLE',
  restricted: 'RESTRICTED',
  not_reported: 'NOT_REPORTED',
};
const STATE_DOTS = {
  connected: 'bg-n-teal-9',
  disconnected: 'bg-n-ruby-9',
  auth_required: 'bg-n-ruby-9',
  restricted: 'bg-n-ruby-9',
  unstable: 'bg-n-amber-9',
  not_reported: 'bg-n-slate-8',
};

const stateKey = computed(() => STATE_KEYS[connection.value.state]);
const stateHint = computed(() =>
  connection.value.state === 'auth_required' && !isUnofficial.value
    ? t('WHATSAPP_CONNECTION.STATE_HINT.AUTH_REQUIRED_OFFICIAL')
    : t(`WHATSAPP_CONNECTION.STATE_HINT.${stateKey.value}`)
);

// A restricted number is not paired again from here: insisting is what the platform reads as evasion.
const canPair = computed(
  () =>
    isUnofficial.value &&
    ['disconnected', 'auth_required'].includes(connection.value.state)
);

const pauseText = computed(() => {
  const reasons = {
    failures: t('WHATSAPP_CONNECTION.SENDING.PAUSED_FAILURES'),
    restricted: t('WHATSAPP_CONNECTION.SENDING.PAUSED_RESTRICTED'),
  };
  if (reasons[policy.value.pause_reason]) {
    return reasons[policy.value.pause_reason];
  }
  return policy.value.paused_by
    ? t('WHATSAPP_CONNECTION.SENDING.PAUSED_BY', {
        name: policy.value.paused_by,
      })
    : t('WHATSAPP_CONNECTION.SENDING.PAUSED');
});

const formatDate = value =>
  value
    ? new Intl.DateTimeFormat(locale.value.replace('_', '-'), {
        dateStyle: 'short',
        timeStyle: 'short',
      }).format(new Date(value))
    : t('WHATSAPP_CONNECTION.NO_RECORD');

const failureText = computed(() => {
  const count = connection.value.consecutive_failures;
  const kind = connection.value.last_failure_kind;
  return kind
    ? `${count} (${t(`WHATSAPP_CONNECTION.FAILURE_KIND.${kind.toUpperCase()}`)})`
    : count;
});

const facts = computed(() => [
  {
    label: t('WHATSAPP_CONNECTION.LAST_SENT'),
    value: formatDate(connection.value.last_sent_at),
  },
  {
    label: t('WHATSAPP_CONNECTION.LAST_RECEIVED'),
    value: formatDate(connection.value.last_received_at),
  },
  {
    label: t('WHATSAPP_CONNECTION.CHECKED_AT'),
    value: formatDate(connection.value.checked_at),
  },
  {
    label: t('WHATSAPP_CONNECTION.CONSECUTIVE_FAILURES'),
    value: failureText.value,
  },
]);

const counts = computed(() => {
  const { today } = overview.value;
  return [
    'attempted',
    'sent',
    'delivered',
    'failed',
    'held',
    'received',
    'replies',
    'proactive',
    'new_contacts',
    'pending',
  ].map(key => ({
    label: t(`WHATSAPP_CONNECTION.TODAY.${key.toUpperCase()}`),
    value: today[key],
  }));
});

const load = async (options = {}) => {
  try {
    const { data } = await OutreachAPI.getPolicy(props.inbox.id, options);
    overview.value = data;
    hasError.value = false;
  } catch (error) {
    hasError.value = !overview.value;
    if (overview.value) useAlert(t('WHATSAPP_CONNECTION.LOAD_ERROR'));
  }
};

const run = async (name, request, message = '') => {
  busy.value = name;
  try {
    const { data } = await request();
    overview.value = data;
    if (message) useAlert(message);
  } catch (error) {
    useAlert(t('WHATSAPP_CONNECTION.SAVE_ERROR'));
  } finally {
    busy.value = '';
  }
};

const check = async () => {
  busy.value = 'check';
  await load({ refresh: true });
  busy.value = '';
};

const togglePause = () =>
  policy.value.paused_at
    ? run('pause', () => OutreachAPI.resume(props.inbox.id))
    : run('pause', () => OutreachAPI.pause(props.inbox.id));

const save = changes =>
  run(
    'save',
    () => OutreachAPI.updatePolicy(props.inbox.id, changes),
    t('WHATSAPP_CONNECTION.SAVED')
  );

const handlePaired = async () => {
  isPairing.value = false;
  await load({ refresh: true });
};

onMounted(load);
</script>

<template>
  <div class="max-w-4xl mx-6">
    <div v-if="!overview" class="py-10">
      <div v-if="hasError" class="flex flex-col items-start gap-3">
        <p class="m-0 text-sm text-n-slate-11" role="alert">
          {{ t('WHATSAPP_CONNECTION.LOAD_ERROR') }}
        </p>
        <NextButton
          slate
          faded
          sm
          :label="t('WHATSAPP_CONNECTION.RETRY')"
          @click="load()"
        />
      </div>
      <Spinner v-else class="mx-auto" />
    </div>

    <div v-else class="flex flex-col divide-y divide-n-weak">
      <section class="pb-8">
        <div class="flex flex-wrap items-center gap-x-3 gap-y-2">
          <h2
            class="flex items-center gap-2 m-0 text-base font-medium text-n-slate-12"
          >
            <span
              class="rounded-full size-2"
              :class="STATE_DOTS[connection.state]"
              aria-hidden="true"
            />
            {{ t(`WHATSAPP_CONNECTION.STATE.${stateKey}`) }}
          </h2>
          <ConnectionKind :kind="connection.kind" />
        </div>
        <p class="mt-2 mb-0 text-sm leading-6 max-w-prose text-n-slate-11">
          {{ stateHint }}
        </p>
        <div v-if="isUnofficial" class="flex flex-wrap gap-2 mt-4">
          <NextButton
            v-if="canPair && !isPairing"
            sm
            :label="t('WHATSAPP_CONNECTION.PAIR_AGAIN')"
            @click="isPairing = true"
          />
          <NextButton
            slate
            faded
            sm
            :label="t('WHATSAPP_CONNECTION.CHECK_NOW')"
            :is-loading="busy === 'check'"
            :disabled="Boolean(busy)"
            @click="check"
          />
        </div>
        <QrcodePairing
          v-if="isPairing && canPair"
          class="py-6 mt-6 border rounded-lg border-n-weak"
          :inbox-id="inbox.id"
          @connected="handlePaired"
        />
        <dl class="grid grid-cols-2 gap-x-6 gap-y-4 mt-6 mb-0 lg:grid-cols-4">
          <div v-for="fact in facts" :key="fact.label">
            <dt class="text-xs font-normal leading-5 text-n-slate-11">
              {{ fact.label }}
            </dt>
            <dd class="m-0 text-sm tabular-nums text-n-slate-12">
              {{ fact.value }}
            </dd>
          </div>
        </dl>
      </section>

      <section class="py-8">
        <h3 class="m-0 text-base font-medium text-n-slate-12">
          {{ t('WHATSAPP_CONNECTION.TODAY.TITLE') }}
        </h3>
        <p class="mt-1 mb-0 text-sm leading-6 max-w-prose text-n-slate-11">
          {{ t('WHATSAPP_CONNECTION.TODAY.HINT') }}
        </p>
        <dl class="grid grid-cols-2 gap-x-6 gap-y-4 mt-4 mb-0 lg:grid-cols-5">
          <div v-for="count in counts" :key="count.label">
            <dt class="text-xs font-normal leading-5 text-n-slate-11">
              {{ count.label }}
            </dt>
            <dd class="m-0 text-lg tabular-nums text-n-slate-12">
              {{ count.value }}
            </dd>
          </div>
        </dl>
      </section>

      <section
        class="flex flex-col items-start justify-between gap-4 py-8 sm:flex-row"
      >
        <div class="max-w-prose">
          <h3 class="m-0 text-base font-medium text-n-slate-12">
            {{
              policy.paused_at
                ? t('WHATSAPP_CONNECTION.SENDING.TITLE_PAUSED')
                : t('WHATSAPP_CONNECTION.SENDING.TITLE_ACTIVE')
            }}
          </h3>
          <p class="mt-1 mb-0 text-sm leading-6 text-n-slate-11">
            {{
              policy.paused_at
                ? pauseText
                : t('WHATSAPP_CONNECTION.SENDING.ACTIVE')
            }}
          </p>
        </div>
        <NextButton
          slate
          faded
          sm
          class="flex-none"
          :label="
            policy.paused_at
              ? t('WHATSAPP_CONNECTION.SENDING.RESUME')
              : t('WHATSAPP_CONNECTION.SENDING.PAUSE')
          "
          :is-loading="busy === 'pause'"
          :disabled="Boolean(busy)"
          @click="togglePause"
        />
      </section>

      <SendingControls
        class="py-8"
        :policy="policy"
        :is-saving="busy === 'save'"
        @save="save"
      />

      <section v-if="isUnofficial" class="pt-8">
        <h3 class="m-0 text-base font-medium text-n-slate-12">
          {{ t('WHATSAPP_CONNECTION.ABOUT.TITLE') }}
        </h3>
        <p class="mt-1 mb-3 text-sm leading-6 max-w-prose text-n-slate-11">
          {{ t('WHATSAPP_CONNECTION.ABOUT.TEXT') }}
        </p>
        <NextButton
          link
          sm
          :label="t('WHATSAPP_GUIDE.OPEN')"
          @click="guideRef.open()"
        />
        <SafetyGuideDialog ref="guideRef" />
      </section>
    </div>
  </div>
</template>
