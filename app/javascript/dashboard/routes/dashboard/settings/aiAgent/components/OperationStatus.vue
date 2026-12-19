<script setup>
import { onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  agent: { type: Object, required: true },
  paused: { type: Boolean, required: true },
});
const { t } = useI18n();
const status = ref(null);
const error = ref(false);
const { run, isPending } = useAbortableRequest();

const load = async () => {
  error.value = false;
  try {
    const response = await run(signal =>
      AiAgentsAPI.operation(props.agent.id, { signal })
    );
    if (response) status.value = response.data;
  } catch {
    error.value = true;
  }
};

watch([() => props.agent, () => props.paused], load);
onMounted(load);
</script>

<template>
  <section class="border-y border-n-weak py-3">
    <header class="flex flex-wrap items-center justify-between gap-2">
      <h2 class="m-0 text-sm font-medium">
        {{ t('AI_AGENT.OPERATION.TITLE') }}
      </h2>
      <Button
        sm
        ghost
        slate
        :label="t('AI_AGENT.OPERATION.REFRESH')"
        :is-loading="isPending"
        @click="load"
      />
    </header>
    <p v-if="error" role="alert" class="m-0 text-sm text-n-ruby-11">
      {{ t('AI_AGENT.USAGE.ERROR') }}
    </p>
    <p v-if="isPending" role="status" class="m-0 text-sm text-n-slate-11">
      {{ t('AI_AGENT.CENTRAL.LOADING') }}
    </p>
    <template v-if="status">
      <dl class="m-0 mt-2 grid gap-x-6 gap-y-1 text-sm sm:grid-cols-[auto_1fr]">
        <dt class="text-n-slate-11">{{ t('AI_AGENT.OPERATION.VERSION') }}</dt>
        <dd>
          {{ status.published_version ?? t('AI_AGENT.USAGE.UNAVAILABLE') }}
        </dd>
        <dt class="text-n-slate-11">{{ t('AI_AGENT.OPERATION.PROVIDER') }}</dt>
        <dd v-if="status.provider_tested">
          {{ t('AI_AGENT.OPERATION.TESTED') }}
        </dd>
        <dd v-else-if="status.provider_configured">
          {{ t('AI_AGENT.OPERATION.CONFIGURED') }}
        </dd>
        <dd v-else>{{ t('AI_AGENT.OPERATION.NO_PROVIDER') }}</dd>
        <dt class="text-n-slate-11">{{ t('AI_AGENT.OPERATION.FAILURES') }}</dt>
        <dd>{{ status.recent_failures }}</dd>
        <dt class="text-n-slate-11">{{ t('AI_AGENT.OPERATION.SOURCES') }}</dt>
        <dd>{{ status.unavailable_sources }}</dd>
        <dt class="text-n-slate-11">{{ t('AI_AGENT.OPERATION.PENDING') }}</dt>
        <dd>{{ status.pending_suggestions }}</dd>
        <dt class="text-n-slate-11">{{ t('AI_AGENT.OPERATION.DRAFT') }}</dt>
        <dd>
          {{
            t(status.draft ? 'AI_AGENT.OPERATION.YES' : 'AI_AGENT.OPERATION.NO')
          }}
        </dd>
      </dl>
      <p
        v-if="status.budget_reason"
        role="status"
        class="m-0 mt-2 text-sm text-n-amber-11"
      >
        {{
          t(
            status.budget_reason === 'monthly_price_unknown'
              ? 'AI_AGENT.USAGE.PRICE_REQUIRED'
              : 'AI_AGENT.USAGE.LIMIT_HIT'
          )
        }}
      </p>
      <ul
        v-if="status.channels.length"
        class="m-0 mt-3 list-none divide-y divide-n-weak border-t border-n-weak"
      >
        <li
          v-for="channel in status.channels"
          :key="channel.id"
          class="flex flex-wrap items-center justify-between gap-x-4 gap-y-1 py-2 text-sm"
        >
          <span class="break-words">{{ channel.inbox }}</span>
          <span>{{
            t(`AI_AGENT.CENTRAL.CHANNELS.MODES.${channel.mode}`)
          }}</span>
          <span class="text-n-slate-11">{{
            t(
              channel.scheduled
                ? 'AI_AGENT.OPERATION.INSIDE'
                : 'AI_AGENT.OPERATION.OUTSIDE'
            )
          }}</span>
        </li>
      </ul>
    </template>
  </section>
</template>
