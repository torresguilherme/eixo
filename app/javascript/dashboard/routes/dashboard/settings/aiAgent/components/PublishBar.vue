<script setup>
import { ref, computed, onMounted, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import PublishReview from './PublishReview.vue';

const props = defineProps({
  agent: { type: Object, required: true },
});
const emit = defineEmits(['published', 'discarded']);
const { t } = useI18n();
const store = useAiAgentsStore();

const draft = ref(null);
const publishedNumber = ref(null);
const loading = ref(false);
const publishing = ref(false);
const reviewDialog = ref(null);
const discardDialog = ref(null);
const discardRevision = ref(null);
const note = ref('');
const reviewedDraft = ref(null);
let loadToken = 0;

const changes = computed(() => draft.value?.changes || []);
const hasDraft = computed(() => Boolean(draft.value));

const load = async () => {
  if (!props.agent?.id) return;
  const agentId = props.agent.id;
  // Switching agents fires load twice (mount + watch). Only the response for
  // the agent selected last may write state, so a slow earlier request never
  // overwrites the agent on screen.
  loadToken += 1;
  const token = loadToken;
  loading.value = true;
  // Clear the previous agent's state so the bar never flashes another agent's
  // "in use" copy while this agent's draft is on its way.
  draft.value = null;
  publishedNumber.value = null;
  try {
    const result = await store.fetchDraft(agentId);
    if (token !== loadToken) return;
    draft.value = result.draft;
    publishedNumber.value = result.publishedNumber;
  } catch (error) {
    if (token === loadToken) useAlert(error.message);
  } finally {
    if (token === loadToken) loading.value = false;
  }
};

const review = () => {
  if (!draft.value) return;
  reviewedDraft.value = draft.value;
  note.value = '';
  reviewDialog.value?.open();
};

const publish = async () => {
  if (!reviewedDraft.value?.revision || publishing.value) return;
  publishing.value = true;
  try {
    const saved = await store.publish(
      props.agent.id,
      note.value,
      reviewedDraft.value.revision
    );
    useAlert(t('AI_AGENT.CENTRAL.PUBLISH.PUBLISHED'));
    emit('published', saved);
  } catch (error) {
    useAlert(error.message);
  } finally {
    publishing.value = false;
    reviewDialog.value?.close();
    await load();
  }
};

const confirmDiscard = () => {
  discardRevision.value = draft.value?.revision;
  discardDialog.value?.open();
};

const discard = async () => {
  try {
    await store.discardDraft(props.agent.id, discardRevision.value);
    useAlert(t('AI_AGENT.CENTRAL.PUBLISH.DISCARDED'));
    emit('discarded');
  } catch (error) {
    useAlert(error.message);
  } finally {
    discardDialog.value?.close();
    await load();
  }
};

onMounted(load);
watch(() => props.agent?.id, load);
defineExpose({ reload: load, review });
</script>

<template>
  <div
    class="flex flex-wrap items-center justify-between gap-3 px-4 py-2.5 rounded-lg outline outline-1 -outline-offset-1 outline-n-weak bg-n-solid-1"
  >
    <div class="flex flex-col gap-0.5 min-w-0">
      <span class="flex items-center gap-2 text-sm font-medium text-n-slate-12">
        <span
          class="size-1.5 rounded-full"
          :class="hasDraft ? 'bg-n-amber-9' : 'bg-n-slate-8'"
        />
        {{
          hasDraft
            ? t('AI_AGENT.CENTRAL.PUBLISH.PENDING')
            : t('AI_AGENT.CENTRAL.PUBLISH.IN_USE')
        }}
      </span>
      <span class="text-xs text-n-slate-11">
        {{
          loading && !hasDraft && !publishedNumber
            ? t('AI_AGENT.CENTRAL.PUBLISH.LOADING')
            : hasDraft
              ? publishedNumber
                ? t('AI_AGENT.CENTRAL.PUBLISH.PENDING_HELP', {
                    count: changes.length,
                  })
                : t('AI_AGENT.CENTRAL.PUBLISH.PENDING_FIRST_HELP', {
                    count: changes.length,
                  })
              : t('AI_AGENT.CENTRAL.PUBLISH.IN_USE_HELP', {
                  number: publishedNumber ?? '—',
                })
        }}
      </span>
    </div>

    <div class="flex flex-wrap items-center gap-2">
      <Button
        v-if="hasDraft"
        ghost
        slate
        sm
        :label="t('AI_AGENT.CENTRAL.PUBLISH.DISCARD')"
        @click="confirmDiscard"
      />
      <Button
        v-if="hasDraft"
        sm
        outline
        :label="t('AI_AGENT.CENTRAL.PUBLISH.REVIEW')"
        @click="review"
      />
      <Button
        v-if="hasDraft"
        sm
        :label="t('AI_AGENT.CENTRAL.PUBLISH.PUBLISH')"
        :is-loading="publishing"
        @click="review"
      />
    </div>

    <Dialog
      ref="discardDialog"
      type="alert"
      :title="t('AI_AGENT.CENTRAL.PUBLISH.DISCARD')"
      :description="t('AI_AGENT.CENTRAL.PUBLISH.DISCARD_HELP')"
      :confirm-button-label="t('AI_AGENT.CENTRAL.PUBLISH.DISCARD')"
      @confirm="discard"
    />

    <Dialog
      ref="reviewDialog"
      type="edit"
      width="2xl"
      overflow-y-auto
      :title="t('AI_AGENT.CENTRAL.PUBLISH.REVIEW_TITLE')"
      :description="t('AI_AGENT.CENTRAL.PUBLISH.REVIEW_HELP')"
      :confirm-button-label="t('AI_AGENT.CENTRAL.PUBLISH.CONFIRM')"
      :is-loading="publishing"
      :disable-confirm-button="!reviewedDraft?.revision"
      @confirm="publish"
    >
      <PublishReview
        v-model:note="note"
        :changes="reviewedDraft?.changes || []"
      />
    </Dialog>
  </div>
</template>
