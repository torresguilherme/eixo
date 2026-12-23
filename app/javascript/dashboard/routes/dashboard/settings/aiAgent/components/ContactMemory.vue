<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { parseAPIErrorResponse } from 'dashboard/store/utils/api';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';

const props = defineProps({
  conversationId: { type: Number, default: null },
  contactId: { type: Number, default: null },
});

const { t } = useI18n();
const context = computed(() => ({
  conversationId: props.conversationId,
  contactId: props.contactId,
}));
const memory = ref(null);
const busy = ref(false);
const error = ref('');
const action = ref(null);
const value = ref('');
const dialog = ref(null);
const keys = ['name', 'email', 'city', 'company', 'preference'];
const fields = computed(() => {
  const facts = memory.value?.facts || {};
  return keys
    .filter(key => facts[key] || memory.value?.profile?.[key])
    .map(key => ({
      key,
      fact: facts[key] || {
        value: memory.value.profile[key],
        status: 'profile',
        source: key === 'email' ? 'crm' : 'channel_profile',
      },
    }));
});

const request = async task => {
  busy.value = true;
  error.value = '';
  try {
    const { data } = await task();
    memory.value = data.payload;
    return true;
  } catch (e) {
    error.value = String(parseAPIErrorResponse(e));
    return false;
  } finally {
    busy.value = false;
  }
};

const onToggle = event => {
  if (event.target.open && !memory.value && !busy.value) {
    request(() => AiAgentsAPI.contactMemory(context.value));
  }
};
const date = stamp =>
  stamp ? new Date(stamp).toLocaleDateString(interfaceLocale()) : '—';
const isOld = (key, fact) => {
  const stale = {
    name: 730,
    email: 365,
    city: 180,
    company: 365,
    preference: 180,
  };
  return (
    fact.updated_at &&
    new Date(fact.updated_at).getTime() < Date.now() - stale[key] * 86400000
  );
};

const begin = (operation, key, fact) => {
  action.value = { operation, key };
  value.value = fact?.value || '';
  dialog.value?.open();
};
const save = async () => {
  const { operation, key } = action.value;
  const payload =
    operation === 'toggle'
      ? { disabled: !memory.value.disabled }
      : {
          operation,
          key,
          value: ['correct', 'confirm'].includes(operation)
            ? value.value.trim()
            : undefined,
        };
  if (
    await request(() => AiAgentsAPI.updateContactMemory(context.value, payload))
  ) {
    dialog.value?.close();
    action.value = null;
  }
};
</script>

<template>
  <details
    class="mb-3 min-w-0 rounded-lg border border-n-weak p-3"
    @toggle="onToggle"
  >
    <summary class="cursor-pointer text-sm font-medium text-n-slate-12">
      {{ t('AI_AGENT.MEMORY.TITLE') }}
    </summary>
    <p v-if="error" role="alert" class="mt-2 text-sm text-n-ruby-11">
      {{ error }}
    </p>
    <p
      v-if="busy && !memory"
      role="status"
      class="mt-2 text-sm text-n-slate-11"
    >
      {{ t('AI_AGENT.CENTRAL.LOADING') }}
    </p>
    <template v-if="memory">
      <p
        v-if="memory.disabled || !fields.length"
        class="mt-2 text-sm text-n-slate-11"
      >
        {{
          t(
            memory.disabled
              ? 'AI_AGENT.MEMORY.DISABLED'
              : 'AI_AGENT.MEMORY.EMPTY'
          )
        }}
      </p>
      <ul
        v-if="!memory.disabled"
        class="m-0 mt-2 list-none divide-y divide-n-weak"
      >
        <li v-for="{ key, fact } in fields" :key="key" class="min-w-0 py-2">
          <h4 class="m-0 text-sm font-medium text-n-slate-12">
            {{ t(`AI_AGENT.MEMORY.FIELDS.${key}`) }}
          </h4>
          <p v-if="fact.value" class="m-0 break-words text-sm text-n-slate-12">
            {{ fact.value }}
          </p>
          <p class="m-0 text-xs text-n-slate-11">
            {{ t(`AI_AGENT.MEMORY.STATES.${fact.status}`) }} ·
            {{ t(`AI_AGENT.MEMORY.SOURCES.${fact.source}`) }}
          </p>
          <p v-if="isOld(key, fact)" class="m-0 text-xs text-n-amber-11">
            {{ t('AI_AGENT.MEMORY.STALE') }}
          </p>
          <dl
            v-if="fact.updated_at"
            class="m-0 grid grid-cols-[auto_1fr] gap-x-2 text-xs text-n-slate-11"
          >
            <dt>{{ t('AI_AGENT.MEMORY.LEARNED') }}</dt>
            <dd>{{ date(fact.learned_at || fact.updated_at) }}</dd>
            <dt>{{ t('AI_AGENT.MEMORY.UPDATED') }}</dt>
            <dd>{{ date(fact.updated_at) }}</dd>
            <template v-if="fact.agent_id">
              <dt>{{ t('AI_AGENT.MEMORY.AGENT') }}</dt>
              <dd>#{{ fact.agent_id }}</dd>
            </template>
          </dl>
          <details
            v-if="fact.previous?.length"
            class="mt-1 text-xs text-n-slate-11"
          >
            <summary class="cursor-pointer">
              {{ t('AI_AGENT.MEMORY.HISTORY') }}
            </summary>
            <ul class="m-0 list-none">
              <li
                v-for="(previous, index) in fact.previous"
                :key="index"
                class="break-words"
              >
                {{ date(previous.updated_at) }} ·
                {{
                  previous.value ||
                  t(`AI_AGENT.MEMORY.STATES.${previous.status}`)
                }}
              </li>
            </ul>
          </details>
          <div v-if="memory.manageable" class="mt-1 flex flex-wrap gap-1">
            <Button
              v-for="operation in [
                'correct',
                'confirm',
                'invalidate',
                'forget',
              ]"
              :key="operation"
              xs
              ghost
              slate
              :disabled="busy"
              :label="t(`AI_AGENT.MEMORY.ACTIONS.${operation}`)"
              @click="begin(operation, key, fact)"
            />
          </div>
        </li>
      </ul>
      <Button
        v-if="memory.manageable"
        class="mt-2"
        sm
        outline
        slate
        :label="
          t(
            memory.disabled
              ? 'AI_AGENT.MEMORY.ENABLE'
              : 'AI_AGENT.MEMORY.DISABLE'
          )
        "
        @click="begin('toggle')"
      />
      <Dialog
        ref="dialog"
        type="edit"
        :title="t('AI_AGENT.MEMORY.TITLE')"
        :confirm-button-label="t('AI_AGENT.MEMORY.CONFIRM')"
        :is-loading="busy"
        @confirm="save"
      >
        <template v-if="action">
          <p
            v-if="['forget', 'toggle'].includes(action.operation)"
            class="text-sm text-n-slate-11"
          >
            {{ t('AI_AGENT.MEMORY.FORGET_HELP') }}
          </p>
          <label
            v-else-if="['correct', 'confirm'].includes(action.operation)"
            class="grid gap-1 text-sm text-n-slate-12"
          >
            {{ t(`AI_AGENT.MEMORY.FIELDS.${action.key}`) }}
            <input v-model="value" type="text" maxlength="200" />
          </label>
          <p v-else class="text-sm text-n-slate-11">
            {{ t('AI_AGENT.MEMORY.INVALIDATE_HELP') }}
          </p>
          <p v-if="error" role="alert" class="text-sm text-n-ruby-11">
            {{ error }}
          </p>
        </template>
      </Dialog>
    </template>
  </details>
</template>
