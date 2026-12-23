<script setup>
import { computed, ref } from 'vue';
import { getI18nKey } from 'dashboard/routes/dashboard/settings/helper/settingsHelper';
import ShowMore from 'dashboard/components/widgets/ShowMore.vue';
import { useI18n } from 'vue-i18n';
import { useStore } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import { dynamicTime } from 'shared/helpers/timeHelper';
import { BaseTableRow, BaseTableCell } from 'dashboard/components-next/table';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  webhook: {
    type: Object,
    required: true,
  },
  index: {
    type: Number,
    required: true,
  },
});

const emit = defineEmits(['edit', 'delete']);
const { t } = useI18n();
const store = useStore();
const isTesting = ref(false);

const KNOWN_ERRORS = ['timeout', 'unreachable', 'address_not_allowed'];
const deliveryError = code => {
  const scope = 'INTEGRATION_SETTINGS.WEBHOOK.DELIVERY.ERRORS';
  if (KNOWN_ERRORS.includes(code)) return t(`${scope}.${code.toUpperCase()}`);
  const status = code.replace('http_', '');
  if (status === '404') return t(`${scope}.HTTP_404`);
  if (['401', '403'].includes(status)) return t(`${scope}.REFUSED`, { status });
  return t(`${scope}.HTTP`, { status });
};

const delivery = computed(() => {
  const { last_delivery_at: at, last_delivery_error: error } = props.webhook;
  const scope = 'INTEGRATION_SETTINGS.WEBHOOK.DELIVERY';
  if (!at) return { text: t(`${scope}.NEVER`), dot: 'bg-n-slate-8' };
  const time = dynamicTime(at);
  return error
    ? {
        text: `${t(`${scope}.FAILED`, { time })} ${deliveryError(error)}`,
        dot: 'bg-n-ruby-9',
        failed: true,
      }
    : { text: t(`${scope}.DELIVERED`, { time }), dot: 'bg-n-teal-9' };
});

const sendTest = async () => {
  isTesting.value = true;
  try {
    const result = await store.dispatch('webhooks/test', props.webhook.id);
    useAlert(
      result.last_delivery_error
        ? deliveryError(result.last_delivery_error)
        : t('INTEGRATION_SETTINGS.WEBHOOK.DELIVERY.TEST_OK')
    );
  } catch {
    useAlert(t('INTEGRATION_SETTINGS.WEBHOOK.DELIVERY.TEST_ERROR'));
  } finally {
    isTesting.value = false;
  }
};
const subscribedEvents = computed(() => {
  const { subscriptions } = props.webhook;
  return subscriptions
    .map(event =>
      t(
        getI18nKey(
          'INTEGRATION_SETTINGS.WEBHOOK.FORM.SUBSCRIPTIONS.EVENTS',
          event
        )
      )
    )
    .join(', ');
});
</script>

<template>
  <BaseTableRow :item="webhook">
    <template #default>
      <BaseTableCell>
        <div
          class="flex flex-wrap gap-x-2 font-medium break-all text-n-slate-12"
        >
          <template v-if="webhook.name">
            {{ webhook.name }}
            <span class="text-n-slate-11">
              {{ webhook.url }}
            </span>
          </template>
          <template v-else>
            {{ webhook.url }}
          </template>
        </div>
        <div class="block mt-1 text-sm text-n-slate-11">
          <span class="font-medium">
            {{ $t('INTEGRATION_SETTINGS.WEBHOOK.SUBSCRIBED_EVENTS') }}:
          </span>
          <ShowMore :text="subscribedEvents" :limit="60" />
        </div>
        <p
          class="flex items-start gap-2 mt-2 mb-0 text-sm"
          :class="delivery.failed ? 'text-n-ruby-11' : 'text-n-slate-11'"
        >
          <span
            class="flex-shrink-0 mt-1.5 rounded-full size-2"
            :class="delivery.dot"
          />
          {{ delivery.text }}
        </p>
      </BaseTableCell>

      <BaseTableCell align="end" class="w-24">
        <div class="flex justify-end gap-3 flex-shrink-0">
          <Button
            v-tooltip.top="$t('INTEGRATION_SETTINGS.WEBHOOK.DELIVERY.TEST')"
            :aria-label="$t('INTEGRATION_SETTINGS.WEBHOOK.DELIVERY.TEST')"
            icon="i-lucide-send"
            slate
            sm
            :is-loading="isTesting"
            :disabled="isTesting"
            @click="sendTest"
          />
          <Button
            v-tooltip.top="$t('INTEGRATION_SETTINGS.WEBHOOK.EDIT.BUTTON_TEXT')"
            :aria-label="$t('INTEGRATION_SETTINGS.WEBHOOK.EDIT.BUTTON_TEXT')"
            icon="i-woot-edit-pen"
            slate
            sm
            @click="emit('edit', webhook)"
          />
          <Button
            v-tooltip.top="
              $t('INTEGRATION_SETTINGS.WEBHOOK.DELETE.BUTTON_TEXT')
            "
            :aria-label="$t('INTEGRATION_SETTINGS.WEBHOOK.DELETE.BUTTON_TEXT')"
            icon="i-woot-bin"
            slate
            sm
            class="hover:enabled:text-n-ruby-11 hover:enabled:bg-n-ruby-2"
            @click="emit('delete', webhook, index)"
          />
        </div>
      </BaseTableCell>
    </template>
  </BaseTableRow>
</template>
