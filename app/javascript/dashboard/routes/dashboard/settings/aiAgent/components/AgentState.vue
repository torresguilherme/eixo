<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  readinessDot,
  readinessKey,
  readinessSection,
  readinessState,
  readinessTone,
} from '../agentReadiness';

// The first thing the owner needs to know: is it answering customers now? If not, why,
// and the one action that solves it.
const props = defineProps({
  agent: { type: Object, required: true },
});
const emit = defineEmits(['goTo', 'review']);

const { t, te } = useI18n();
const store = useAiAgentsStore();
const working = ref(false);

const state = computed(() => readinessState(props.agent));
const others = computed(() => props.agent.readiness?.blockers?.slice(1) || []);
const panelClass = computed(
  () =>
    ({
      teal: 'border-n-teal-6 bg-n-teal-2',
      ruby: 'border-n-ruby-6 bg-n-ruby-2',
      amber: 'border-n-amber-6 bg-n-amber-2',
      slate: 'border-n-weak bg-n-solid-1',
    })[readinessTone(state.value)]
);

const hasAction = code => te(readinessKey(code, 'ACTION'));

const perform = async change => {
  if (working.value) return;
  working.value = true;
  try {
    await change();
  } catch (error) {
    useAlert(error.message);
  } finally {
    working.value = false;
  }
};

const solve = code => {
  if (code === 'unpublished') return emit('review');
  if (code === 'agent_off')
    return perform(() => store.save({ id: props.agent.id, enabled: true }));
  if (code === 'company_paused') return perform(() => store.setPaused(false));
  return emit('goTo', readinessSection(code));
};
</script>

<template>
  <section
    class="flex flex-col gap-4 p-5 border rounded-lg"
    :class="panelClass"
    aria-live="polite"
    data-test="agent-state"
  >
    <div class="flex flex-wrap items-start justify-between gap-4">
      <div class="flex min-w-0 gap-3 flex-1 basis-72">
        <span
          class="mt-2 rounded-full size-2 shrink-0"
          :class="readinessDot(state)"
          aria-hidden="true"
        />
        <div class="min-w-0">
          <h2 class="m-0 text-lg font-semibold text-n-slate-12 text-balance">
            {{ t(readinessKey(state, 'TITLE')) }}
          </h2>
          <p class="mt-1 mb-0 text-sm text-n-slate-11 max-w-prose">
            {{ t(readinessKey(state, 'HELP')) }}
          </p>
        </div>
      </div>
      <div class="flex flex-wrap gap-2">
        <Button
          v-if="hasAction(state)"
          size="sm"
          :label="t(readinessKey(state, 'ACTION'))"
          :is-loading="working"
          data-test="agent-state-action"
          @click="solve(state)"
        />
        <Button
          size="sm"
          outline
          slate
          :label="t('AI_AGENT.CENTRAL.OVERVIEW.TEST')"
          @click="emit('goTo', 'lab')"
        />
      </div>
    </div>
    <div v-if="others.length" class="ps-5">
      <h3 class="mb-1 text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.READINESS.ALSO') }}
      </h3>
      <ul class="p-0 m-0 list-none">
        <li v-for="code in others" :key="code">
          <button
            type="button"
            class="flex items-center gap-2 p-0 text-sm bg-transparent border-0 min-h-9 text-start text-n-slate-12 hover:underline focus-visible:outline-2 focus-visible:outline-n-brand"
            @click="solve(code)"
          >
            {{ t(readinessKey(code, 'TITLE')) }}
            <span
              class="i-lucide-chevron-right size-4 shrink-0 text-n-slate-11 rtl:rotate-180"
              aria-hidden="true"
            />
          </button>
        </li>
      </ul>
    </div>
  </section>
</template>
