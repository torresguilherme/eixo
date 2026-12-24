<script setup>
import { nextTick, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import CalculationList from './CalculationList.vue';
import { useRunLabels } from '../useRunLabels';

const props = defineProps({
  agentId: { type: Number, required: true },
  version: { type: String, required: true },
  channel: { type: [Number, String], default: '' },
});
const { t } = useI18n();
const { checksText } = useRunLabels();
const message = ref('');
const confirmed = ref(false);
const busy = ref(false);
const error = ref('');
const reply = ref('');
const diagnostics = ref({});
const form = ref(null);
const confirmation = ref(null);

const send = async () => {
  if (!confirmed.value || busy.value || !message.value.trim()) return;
  const focusedHere = form.value?.contains(document.activeElement);
  busy.value = true;
  confirmed.value = false;
  error.value = '';
  reply.value = '';
  const testedVersion = props.version;
  const testedChannel = props.channel;
  try {
    const { data } = await AiAgentsAPI.runPaidLab(props.agentId, {
      confirm_credit_use: true,
      version: testedVersion,
      channel_id: testedChannel || undefined,
      simulation: {
        messages: [{ role: 'user', content: message.value.trim() }],
      },
    });
    if (props.version === testedVersion && props.channel === testedChannel)
      ({ reply: reply.value, diagnostics: diagnostics.value = {} } =
        data.payload);
  } catch (e) {
    error.value = e.response?.data?.message || t('AI_AGENT.PAID_LAB.ERROR');
  } finally {
    busy.value = false;
    await nextTick();
    if (focusedHere && document.activeElement === document.body) {
      confirmation.value?.focus();
    }
  }
};
watch([() => props.version, () => props.channel], () => {
  confirmed.value = false;
  reply.value = '';
});
</script>

<template>
  <details class="border-y border-n-weak py-3 text-sm">
    <summary class="cursor-pointer font-medium">
      {{ t('AI_AGENT.PAID_LAB.TITLE') }}
    </summary>
    <form ref="form" class="mt-3 flex flex-col gap-3" @submit.prevent="send">
      <p class="m-0 text-n-slate-11">{{ t('AI_AGENT.PAID_LAB.HELP') }}</p>
      <label class="flex flex-col gap-1">
        {{ t('AI_AGENT.PAID_LAB.INPUT') }}
        <textarea
          v-model="message"
          rows="2"
          maxlength="1500"
          required
          class="!mb-0"
        />
      </label>
      <label class="flex min-h-8 items-center gap-2">
        <input ref="confirmation" v-model="confirmed" type="checkbox" />
        {{ t('AI_AGENT.PAID_LAB.CONFIRM') }}
      </label>
      <Button
        :disabled="!confirmed || busy"
        :label="t('AI_AGENT.PAID_LAB.RUN')"
        :is-loading="busy"
        class="self-start"
        type="submit"
        sm
      />
      <p v-if="error" role="alert" class="m-0 text-n-ruby-11">{{ error }}</p>
      <div role="status" :class="busy || reply ? '' : 'sr-only'">
        <p v-if="busy" class="m-0 text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.LOADING') }}
        </p>
        <template v-if="reply">
          <h3 class="m-0 text-sm font-medium">
            {{ t('AI_AGENT.PAID_LAB.REPLY') }}
          </h3>
          <p class="m-0 whitespace-pre-wrap break-words">{{ reply }}</p>
          <p
            v-if="diagnostics.codes?.length"
            class="m-0 mt-2 text-xs text-n-slate-11"
          >
            {{
              t('AI_AGENT.RUNS.CHECKED', {
                list: checksText(diagnostics.codes),
              })
            }}
          </p>
          <CalculationList
            class="mt-2"
            :calculations="diagnostics.calculations"
            :lookups="diagnostics.lookups"
          />
        </template>
      </div>
    </form>
  </details>
</template>
