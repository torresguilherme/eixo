<script setup>
import { ref, nextTick, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  agentName: { type: String, default: '' },
  canTest: { type: Boolean, default: false },
  runPreview: { type: Function, required: true },
  // Changing it (the settings changed) restarts the conversation.
  resetKey: { type: String, default: '' },
});

const { t } = useI18n();
const messages = ref([]);
const draft = ref('');
const thinking = ref(false);
const error = ref('');
const list = ref(null);

const suggestions = [
  'AI_AGENT.TEST.SUGGESTION_1',
  'AI_AGENT.TEST.SUGGESTION_2',
  'AI_AGENT.TEST.SUGGESTION_3',
];

const scrollDown = async () => {
  await nextTick();
  if (list.value) list.value.scrollTop = list.value.scrollHeight;
};

const send = async text => {
  const content = (text ?? draft.value).trim();
  if (!content || thinking.value || !props.canTest) return;
  draft.value = '';
  error.value = '';
  messages.value.push({ role: 'user', content });
  thinking.value = true;
  scrollDown();
  try {
    const result = await props.runPreview(
      messages.value.map(({ role, content: body }) => ({ role, content: body }))
    );
    messages.value.push({
      role: 'assistant',
      content: result.reply,
      handoff: result.handoff,
      reason: result.handoffReason,
    });
  } catch (e) {
    error.value = e.message || t('AI_AGENT.TEST.ERROR');
    messages.value.pop();
    draft.value = content;
  } finally {
    thinking.value = false;
    scrollDown();
  }
};

const restart = () => {
  messages.value = [];
  error.value = '';
};

watch(() => props.resetKey, restart);
</script>

<template>
  <section
    class="flex flex-col overflow-hidden rounded-xl outline outline-1 outline-n-weak bg-n-solid-1 h-[34rem]"
  >
    <header
      class="flex items-center justify-between gap-2 px-4 py-3 border-b border-n-weak"
    >
      <div class="flex items-center gap-2 min-w-0">
        <span
          class="flex items-center justify-center rounded-full size-8 bg-n-teal-9 text-white"
        >
          <span class="i-lucide-sparkles size-4" />
        </span>
        <div class="min-w-0">
          <p class="text-sm font-semibold truncate text-n-slate-12">
            {{ agentName || t('AI_AGENT.DEFAULTS.NAME') }}
          </p>
          <p class="text-xs text-n-slate-10">
            {{ t('AI_AGENT.TEST.SUBTITLE') }}
          </p>
        </div>
      </div>
      <Button
        v-if="messages.length"
        xs
        ghost
        slate
        icon="i-lucide-rotate-ccw"
        :label="t('AI_AGENT.TEST.RESTART')"
        @click="restart"
      />
    </header>

    <div
      ref="list"
      class="flex flex-col flex-1 gap-2 p-4 overflow-y-auto bg-n-alpha-1"
    >
      <div
        v-if="!messages.length"
        class="flex flex-col items-center justify-center flex-1 gap-3 text-center"
      >
        <span class="i-lucide-messages-square size-8 text-n-slate-9" />
        <p class="text-sm text-n-slate-11 max-w-[18rem]">
          {{
            canTest ? t('AI_AGENT.TEST.EMPTY') : t('AI_AGENT.TEST.NEEDS_KEY')
          }}
        </p>
        <div v-if="canTest" class="flex flex-wrap justify-center gap-2">
          <button
            v-for="key in suggestions"
            :key="key"
            type="button"
            class="px-3 py-1 text-xs rounded-full bg-n-solid-1 outline outline-1 outline-n-weak text-n-slate-12 hover:bg-n-alpha-2"
            @click="send(t(key))"
          >
            {{ t(key) }}
          </button>
        </div>
      </div>
      <template v-for="(message, index) in messages" :key="index">
        <div
          class="max-w-[85%] px-3 py-2 text-sm rounded-xl whitespace-pre-wrap"
          :class="
            message.role === 'user'
              ? 'self-end bg-n-solid-blue text-n-slate-12'
              : 'self-start bg-n-solid-1 text-n-slate-12 outline outline-1 outline-n-weak'
          "
        >
          {{ message.content }}
        </div>
        <p
          v-if="message.handoff"
          class="self-start flex items-center gap-1 px-2 text-xs text-n-amber-11"
        >
          <span class="i-lucide-user-round-check size-3.5" />
          {{ t('AI_AGENT.TEST.HANDOFF', { reason: message.reason || '-' }) }}
        </p>
      </template>
      <div
        v-if="thinking"
        class="self-start px-3 py-2 text-sm rounded-xl bg-n-solid-1 text-n-slate-10 outline outline-1 outline-n-weak"
      >
        {{ t('AI_AGENT.TEST.THINKING') }}
      </div>
    </div>

    <p v-if="error" class="px-4 pt-2 text-xs text-n-ruby-11">{{ error }}</p>
    <form
      class="flex gap-2 p-3 border-t border-n-weak"
      @submit.prevent="send()"
    >
      <input
        v-model="draft"
        type="text"
        class="flex-1 !mb-0 text-sm"
        :disabled="!canTest || thinking"
        :placeholder="t('AI_AGENT.TEST.PLACEHOLDER')"
      />
      <Button
        type="submit"
        icon="i-lucide-send-horizontal"
        :disabled="!canTest || thinking || !draft.trim()"
      />
    </form>
  </section>
</template>
