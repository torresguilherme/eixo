<script setup>
import { computed, nextTick, onMounted, onUnmounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { emitter } from 'shared/helpers/mitt';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import ConversationAPI from 'dashboard/api/conversations';
import Button from 'dashboard/components-next/button/Button.vue';
import CalculationList from 'dashboard/routes/dashboard/settings/aiAgent/components/CalculationList.vue';
import { useRunLabels } from 'dashboard/routes/dashboard/settings/aiAgent/useRunLabels';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';

const props = defineProps({
  conversationId: { type: Number, required: true },
  activity: { type: String, default: '' },
});

const { t } = useI18n();
const { checksText } = useRunLabels();
const { run, abort } = useAbortableRequest();
const available = ref(false);
const suggestion = ref(null);
const panel = ref(null);
const edit = ref(null);
const field = ref(null);
const editButton = ref(null);
const error = ref('');
const busy = ref(false);
const status = computed(() => suggestion.value?.status);
const generating = computed(() =>
  ['queued', 'generating'].includes(status.value)
);
const requestId = computed(() => suggestion.value?.id ?? null);
const visibleStatus = computed(() =>
  ['queued', 'generating', 'stale', 'blocked'].includes(status.value)
);
const announcement = computed(() => {
  if (generating.value) return t('AI_AGENT.SUGGESTION.QUEUED');

  const labels = {
    stale: t('AI_AGENT.SUGGESTION.STALE'),
    blocked: t('AI_AGENT.SUGGESTION.BLOCKED'),
    ready: t('AI_AGENT.SUGGESTION.READY_STATUS'),
    sent: t('AI_AGENT.SUGGESTION.SENT_STATUS'),
    discarded: t('AI_AGENT.SUGGESTION.DISCARDED_STATUS'),
  };
  const label = labels[status.value];
  return label === error.value ? '' : label || '';
});
const errors = {
  409: 'AI_AGENT.SUGGESTION.STALE',
  422: 'AI_AGENT.SUGGESTION.REJECTED',
};

const refresh = async () => {
  const id = props.conversationId;
  try {
    const response = await run(signal =>
      ConversationAPI.getAgentSuggestion(id, { signal })
    );
    if (!response || id !== props.conversationId) return;
    available.value = response.data.available;
    suggestion.value = response.data.suggestion || null;
  } catch {
    if (available.value) error.value = t('AI_AGENT.SUGGESTION.ERROR');
  }
};

const perform = async (action, content) => {
  if (busy.value) return;
  const focusedHere = panel.value?.contains(document.activeElement);
  busy.value = true;
  error.value = '';
  try {
    if (action === 'request') {
      const { data } = await ConversationAPI.requestAgentSuggestion(
        props.conversationId,
        requestId.value
      );
      abort();
      suggestion.value = data.suggestion;
    } else {
      await ConversationAPI.reviewAgentSuggestion(
        props.conversationId,
        requestId.value,
        action,
        content
      );
    }
    edit.value = null;
  } catch (e) {
    error.value = t(errors[e.response?.status] || 'AI_AGENT.SUGGESTION.ERROR');
  } finally {
    busy.value = false;
    await refresh();
    await nextTick();
    if (focusedHere && document.activeElement === document.body) {
      panel.value?.focus();
    }
  }
};

const startEditing = async () => {
  edit.value = suggestion.value.content;
  await nextTick();
  field.value?.focus();
};

const cancelEditing = async () => {
  edit.value = null;
  await nextTick();
  editButton.value?.$el.focus();
};

const notice = data => {
  if (data.id === props.conversationId) refresh();
};

watch(
  () => props.activity,
  () => {
    if (available.value) refresh();
  }
);
watch([requestId, status], () => {
  if (status.value !== 'ready') edit.value = null;
});
onMounted(() => {
  emitter.on('ai_reply_suggestion.updated', notice);
  emitter.on(BUS_EVENTS.WEBSOCKET_RECONNECT, refresh);
  refresh();
});
onUnmounted(() => {
  emitter.off('ai_reply_suggestion.updated', notice);
  emitter.off(BUS_EVENTS.WEBSOCKET_RECONNECT, refresh);
});
</script>

<template>
  <section
    v-if="available"
    ref="panel"
    :aria-label="t('AI_AGENT.SUGGESTION.TITLE')"
    tabindex="-1"
    class="flex min-w-0 flex-col gap-2 border-t border-n-weak px-3 py-2 text-sm"
    @keydown.enter.stop
  >
    <p v-if="error" role="alert" class="m-0 text-n-ruby-11">{{ error }}</p>
    <p
      role="status"
      :class="visibleStatus && announcement ? 'm-0 text-n-slate-11' : 'sr-only'"
    >
      {{ announcement }}
    </p>
    <template v-if="status === 'ready'">
      <label v-if="edit !== null" class="flex flex-col gap-1 text-n-slate-12">
        {{ t('AI_AGENT.SUGGESTION.TITLE') }}
        <textarea ref="field" v-model="edit" rows="3" maxlength="4000" />
      </label>
      <details v-else open>
        <summary class="cursor-pointer font-medium text-n-slate-12">
          {{ t('AI_AGENT.SUGGESTION.TITLE') }}
        </summary>
        <p
          class="m-0 mt-1 max-h-32 overflow-auto whitespace-pre-wrap break-words"
        >
          {{ suggestion.content }}
        </p>
      </details>
    </template>
    <details
      v-if="
        suggestion?.sources?.length ||
        suggestion?.calculations?.length ||
        suggestion?.guard_codes?.length
      "
      class="text-xs text-n-slate-11"
    >
      <summary class="cursor-pointer">
        {{ t('AI_AGENT.SUGGESTION.DIAGNOSTICS') }}
      </summary>
      <CalculationList :calculations="suggestion.calculations || undefined" />
      <ul class="m-0 break-words ps-4">
        <li v-for="source in suggestion.sources" :key="source.code">
          {{ source.title }}
        </li>
        <li v-if="suggestion.guard_codes?.length">
          {{
            t('AI_AGENT.RUNS.CHECKED', {
              list: checksText(suggestion.guard_codes),
            })
          }}
        </li>
      </ul>
    </details>
    <div v-if="!generating" class="flex flex-wrap gap-2">
      <template v-if="status === 'ready'">
        <Button
          sm
          :label="t('AI_AGENT.SUGGESTION.SEND')"
          :disabled="busy || (edit !== null && !edit.trim())"
          @click="perform('approve', edit ?? undefined)"
        />
        <Button
          v-if="edit === null"
          ref="editButton"
          sm
          ghost
          slate
          :disabled="busy"
          :label="t('AI_AGENT.SUGGESTION.EDIT')"
          @click="startEditing"
        />
        <Button
          v-else
          sm
          ghost
          slate
          :disabled="busy"
          :label="t('AI_AGENT.SUGGESTION.CANCEL')"
          @click="cancelEditing"
        />
      </template>
      <Button
        v-if="['ready', 'blocked'].includes(status)"
        sm
        ghost
        slate
        :disabled="busy"
        :label="t('AI_AGENT.SUGGESTION.DISCARD')"
        @click="perform('discard')"
      />
      <Button
        sm
        ghost
        slate
        :disabled="busy"
        :label="
          t(
            requestId
              ? 'AI_AGENT.SUGGESTION.REGENERATE'
              : 'AI_AGENT.SUGGESTION.REQUEST'
          )
        "
        @click="perform('request')"
      />
    </div>
  </section>
</template>
