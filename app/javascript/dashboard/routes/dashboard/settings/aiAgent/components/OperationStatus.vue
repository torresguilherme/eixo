<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  agent: { type: Object, required: true },
  provider: { type: Object, required: true },
});
const { t } = useI18n();
const status = ref(null);
const error = ref(false);
const { run, isPending } = useAbortableRequest();

const rows = computed(() => {
  if (!status.value) return [];
  const label = key => t(`AI_AGENT.OPERATION.${key}`);
  const { provider } = props;
  let test = 'NO_PROVIDER';
  if (status.value.provider_configured) test = 'CONFIGURED';
  if (status.value.provider_tested) test = 'TESTED';
  return [
    [label('VERSION'), status.value.published_version ?? label('NONE')],
    [label('DRAFT'), label(status.value.draft ? 'YES' : 'NO')],
    [
      t('AI_AGENT.CENTRAL.OVERVIEW.PROVIDER'),
      [provider.provider, provider.model].filter(Boolean).join(' · ') ||
        t('AI_AGENT.CENTRAL.OVERVIEW.NONE'),
    ],
    [label('PROVIDER'), label(test)],
    [label('FAILURES'), status.value.recent_failures],
    [label('SOURCES'), status.value.unavailable_sources],
    [label('PENDING'), status.value.pending_suggestions],
  ].map(([name, value]) => ({ name, value }));
});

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

watch(() => props.agent, load);
onMounted(load);
</script>

<template>
  <details class="py-3 border-y border-n-weak">
    <summary class="text-sm font-medium cursor-pointer text-n-slate-12">
      {{ t('AI_AGENT.OPERATION.TITLE') }}
    </summary>
    <p v-if="error" role="alert" class="mt-3 mb-0 text-sm text-n-ruby-11">
      {{ t('AI_AGENT.USAGE.ERROR') }}
    </p>
    <p
      v-else-if="isPending && !status"
      role="status"
      class="mt-3 mb-0 text-sm text-n-slate-11"
    >
      {{ t('AI_AGENT.CENTRAL.LOADING') }}
    </p>
    <dl
      v-if="rows.length"
      class="grid mt-3 mb-0 text-sm gap-x-6 gap-y-2 sm:grid-cols-[auto_1fr]"
    >
      <template v-for="row in rows" :key="row.name">
        <dt class="text-n-slate-11">{{ row.name }}</dt>
        <dd class="m-0 break-words tabular-nums text-n-slate-12">
          {{ row.value }}
        </dd>
      </template>
    </dl>
    <Button
      sm
      ghost
      slate
      class="mt-2 -ms-3"
      :label="t('AI_AGENT.OPERATION.REFRESH')"
      :is-loading="isPending"
      @click="load"
    />
  </details>
</template>
