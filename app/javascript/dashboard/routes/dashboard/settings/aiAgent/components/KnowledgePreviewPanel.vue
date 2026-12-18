<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

const props = defineProps({
  agentId: { type: Number, required: true },
});
const emit = defineEmits(['changed']);
const { t } = useI18n();
const store = useAiAgentsStore();

const panel = ref(null);
const source = ref(null);
const chunks = ref([]);
const conflicts = ref([]);
const loading = ref(false);

const open = async item => {
  source.value = item;
  chunks.value = [];
  conflicts.value = [];
  panel.value?.open();
  loading.value = true;
  const [content, found] = await Promise.all([
    store.fetchKnowledgeContent(props.agentId, item.id),
    store.fetchKnowledgeConflicts(props.agentId, item.id),
  ]);
  if (content && !(content instanceof Error)) chunks.value = content.chunks;
  if (found && !(found instanceof Error)) conflicts.value = found;
  loading.value = false;
};

const resolve = async (conflict, status) => {
  const ok = await store.resolveKnowledgeConflict(
    props.agentId,
    conflict.id,
    status
  );
  if (ok) {
    useAlert(t('AI_AGENT.CENTRAL.KNOWLEDGE.CONFLICT_RESOLVED'));
    conflicts.value = conflicts.value.filter(item => item.id !== conflict.id);
    emit('changed');
  }
};

// A row chunk carries its columns; a passage carries plain text. Anything else
// (a future kind) is shown as text, never as markup.
const isRow = chunk => chunk.kind === 'row';
const rowColumns = chunk => {
  const headers = chunk.data?.headers || [];
  const values = chunk.data?.values || [];
  return headers.map((header, index) => ({
    header,
    value: values[index] ?? '',
  }));
};

defineExpose({ open });
</script>

<template>
  <SidePanel
    ref="panel"
    width="2xl"
    :title="source?.name || ''"
    :description="t('AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.HELP')"
  >
    <div v-if="loading" class="flex items-center justify-center py-10">
      <Spinner :size="24" />
    </div>

    <div v-else class="flex flex-col gap-5">
      <!-- Conflicts first: they block an answer until decided. -->
      <section v-if="conflicts.length" class="flex flex-col gap-3">
        <h3 class="m-0 text-sm font-semibold text-n-amber-11">
          {{
            t('AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.CONFLICTS_TITLE', {
              count: conflicts.length,
            })
          }}
        </h3>
        <article
          v-for="conflict in conflicts"
          :key="conflict.id"
          class="flex flex-col gap-3 p-3 rounded-lg outline outline-1 -outline-offset-1 outline-n-amber-6 bg-n-amber-2"
        >
          <p class="m-0 text-xs text-n-amber-11">
            {{
              t('AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.CONFLICT_HELP', {
                kind: t(
                  `AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.KINDS.${conflict.kind}`
                ),
                name: conflict.catalogProduct?.name || '—',
              })
            }}
          </p>
          <div v-if="conflict.chunk?.data" class="text-xs text-n-slate-12">
            <template v-if="conflict.chunk.data.headers">
              <span class="font-medium">
                {{
                  conflict.chunk.data.headers
                    .map(
                      (h, i) => `${h}: ${conflict.chunk.data.values?.[i] ?? ''}`
                    )
                    .join(' · ')
                }}
              </span>
            </template>
            <template v-else>{{ conflict.chunk.data.text }}</template>
          </div>
          <div class="flex flex-wrap items-center gap-2">
            <Button
              sm
              :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.KEEP_CATALOG')"
              @click="resolve(conflict, 'resolved')"
            />
            <Button
              outline
              slate
              sm
              :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.KEEP_DOCUMENT')"
              @click="resolve(conflict, 'dismissed')"
            />
          </div>
        </article>
      </section>

      <!-- Extracted content -->
      <section class="flex flex-col gap-3">
        <h3 class="m-0 text-sm font-semibold text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.CONTENT_TITLE') }}
        </h3>
        <p v-if="!chunks.length" class="m-0 text-sm text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.PREVIEW.NO_CONTENT') }}
        </p>

        <template v-for="chunk in chunks" :key="chunk.id">
          <!-- Spreadsheet line: every column shown, as a closed block. -->
          <div
            v-if="isRow(chunk)"
            class="overflow-hidden rounded-lg outline outline-1 -outline-offset-1 outline-n-weak"
          >
            <table class="w-full text-xs border-collapse">
              <thead>
                <tr class="bg-n-alpha-1">
                  <th
                    v-for="column in rowColumns(chunk)"
                    :key="column.header"
                    class="px-2 py-1.5 font-medium text-start text-n-slate-11"
                  >
                    {{ column.header }}
                  </th>
                </tr>
              </thead>
              <tbody>
                <tr class="border-t border-n-weak">
                  <td
                    v-for="(column, index) in rowColumns(chunk)"
                    :key="index"
                    class="px-2 py-1.5 text-n-slate-12"
                  >
                    {{ column.value }}
                  </td>
                </tr>
              </tbody>
            </table>
          </div>

          <!-- Passage / typed text: plain, wrap-preserving, never as markup. -->
          <p
            v-else
            class="m-0 px-3 py-2 text-sm whitespace-pre-wrap rounded-lg bg-n-alpha-1 text-n-slate-12"
          >
            {{ chunk.data?.text || '' }}
          </p>
        </template>
      </section>
    </div>
  </SidePanel>
</template>
