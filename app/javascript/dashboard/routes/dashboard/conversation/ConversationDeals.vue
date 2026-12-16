<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import camelcaseKeys from 'camelcase-keys';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import CrmDealConversationsAPI from 'dashboard/api/crm/dealConversations';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import {
  CRM_DEAL_STATUSES,
  CRM_STAGE_TYPES,
} from 'dashboard/helper/crm/constants';
import {
  buildDealCreateParams,
  buildMoveParams,
} from 'dashboard/helper/crm/dealPayload';
import {
  dealStageColor,
  formatDealValue,
} from 'dashboard/helper/crm/dealFormatters';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

// The sales side of a conversation, as in a CRM where chat and lead are one:
// the contact's deals with their stage, a stage change in place and a
// one-click deal for the conversation. Local state only, so the pipeline
// board's list in the deals store is never replaced by this contact's deals.
const props = defineProps({
  conversationId: { type: [Number, String], required: true },
  contactId: { type: [Number, String], default: null },
  contactName: { type: String, default: '' },
});

const { t } = useI18n();
const router = useRouter();
const { accountScopedRoute } = useAccount();
const pipelinesStore = useCrmPipelinesStore();

const deals = ref([]);
const isLoading = ref(false);
const isCreating = ref(false);
const movingId = ref(null);

const camelize = data =>
  camelcaseKeys(data || {}, { deep: true, stopPaths: ['custom_attributes'] });

// Open deals first, then the most recently updated.
const sortedDeals = computed(() =>
  [...deals.value].sort((a, b) => {
    const openA = a.status === CRM_DEAL_STATUSES.OPEN ? 0 : 1;
    const openB = b.status === CRM_DEAL_STATUSES.OPEN ? 0 : 1;
    return openA - openB || (b.updatedAt || 0) - (a.updatedAt || 0);
  })
);

const defaultPipeline = computed(() => pipelinesStore.getDefaultPipeline);
const firstOpenStage = computed(() =>
  (defaultPipeline.value?.pipelineStages || []).find(
    stage => stage.stageType === CRM_STAGE_TYPES.OPEN
  )
);

// Lost needs a reason, which the deal page asks for: offer open and won here.
const stageOptions = deal =>
  (pipelinesStore.getPipeline(deal.pipelineId)?.pipelineStages || [])
    .filter(stage => stage.stageType !== CRM_STAGE_TYPES.LOST)
    .map(stage => ({ value: stage.id, label: stage.name }));

const load = async () => {
  if (!props.contactId) {
    deals.value = [];
    return;
  }
  isLoading.value = true;
  try {
    const [{ data }] = await Promise.all([
      CrmDealsAPI.get({ contact_id: props.contactId }),
      pipelinesStore.ensureLoaded(),
    ]);
    deals.value = camelize(data.payload || []);
  } catch {
    deals.value = [];
  } finally {
    isLoading.value = false;
  }
};

const openDeal = deal =>
  router.push(accountScopedRoute('crm_deal_detail_index', { dealId: deal.id }));

const moveDeal = async (deal, stageId) => {
  const target = Number(stageId);
  if (!target || target === deal.pipelineStageId) return;
  movingId.value = deal.id;
  try {
    const { data } = await CrmDealsAPI.move(
      deal.id,
      buildMoveParams({ pipelineStageId: target })
    );
    const updated = camelize(data.payload);
    deals.value = deals.value.map(item =>
      item.id === updated.id ? updated : item
    );
    useAlert(t('CRM.PIPELINE.MOVE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CRM.PIPELINE.MOVE_ERROR'));
  } finally {
    movingId.value = null;
  }
};

const createDeal = async () => {
  if (!defaultPipeline.value || !firstOpenStage.value) {
    router.push(accountScopedRoute('crm_pipeline_index'));
    return;
  }
  isCreating.value = true;
  try {
    const { data } = await CrmDealsAPI.create(
      buildDealCreateParams({
        name: props.contactName || t('CONVERSATION_DEALS.DEFAULT_NAME'),
        value: 0,
        pipelineId: defaultPipeline.value.id,
        pipelineStageId: firstOpenStage.value.id,
        contactId: props.contactId,
      })
    );
    const deal = camelize(data.payload);
    // Link this conversation so the deal page shows where it came from.
    await CrmDealConversationsAPI.create(deal.id, {
      conversation_id: props.conversationId,
    }).catch(() => {});
    deals.value = [deal, ...deals.value];
    useAlert(t('CONVERSATION_DEALS.CREATED'));
  } catch (error) {
    useAlert(error.message || t('CRM.FORM.SAVE_ERROR'));
  } finally {
    isCreating.value = false;
  }
};

watch(() => props.contactId, load, { immediate: true });
</script>

<template>
  <div class="flex flex-col gap-2 px-2 pb-2">
    <div v-if="isLoading" class="flex justify-center py-3">
      <Spinner />
    </div>
    <template v-else>
      <p v-if="!sortedDeals.length" class="mb-0 text-sm text-n-slate-11">
        {{ t('CONVERSATION_DEALS.EMPTY') }}
      </p>
      <article
        v-for="deal in sortedDeals"
        :key="deal.id"
        class="flex flex-col gap-2 p-2.5 rounded-lg outline outline-1 outline-n-weak bg-n-solid-1"
      >
        <div class="flex items-start justify-between gap-2">
          <button
            type="button"
            class="p-0 text-sm font-medium text-start text-n-slate-12 hover:underline line-clamp-2"
            @click="openDeal(deal)"
          >
            {{ deal.name }}
          </button>
          <span class="text-sm font-semibold shrink-0 text-n-slate-12">
            {{ formatDealValue(deal.value, deal.currency) }}
          </span>
        </div>
        <label
          v-if="deal.status === 'open'"
          class="flex items-center gap-2 text-xs text-n-slate-11"
        >
          <span
            class="rounded-full size-2 shrink-0"
            :style="{ background: dealStageColor(deal.pipelineStage) }"
          />
          <select
            :value="deal.pipelineStageId"
            :disabled="movingId === deal.id"
            :aria-label="t('CONVERSATION_DEALS.STAGE')"
            class="flex-1 min-w-0 h-10 px-2 py-0 mb-0 text-sm rounded-md sm:h-8 bg-n-alpha-1 text-n-slate-12 border-0"
            @change="moveDeal(deal, $event.target.value)"
          >
            <option
              v-for="option in stageOptions(deal)"
              :key="option.value"
              :value="option.value"
            >
              {{ option.label }}
            </option>
          </select>
        </label>
        <p
          v-else
          class="flex items-center gap-1.5 mb-0 text-xs font-medium"
          :class="deal.status === 'won' ? 'text-n-teal-11' : 'text-n-ruby-11'"
        >
          <span
            :class="
              deal.status === 'won' ? 'i-lucide-trophy' : 'i-lucide-circle-x'
            "
            class="size-3.5"
          />
          {{
            deal.status === 'won'
              ? t('CONVERSATION_DEALS.WON')
              : t('CONVERSATION_DEALS.LOST')
          }}
        </p>
        <router-link
          class="inline-flex items-center min-h-10 text-sm text-n-blue-11 sm:hidden"
          :to="
            accountScopedRoute(
              'crm_deal_detail_index',
              { dealId: deal.id },
              { tab: 'tasks' }
            )
          "
        >
          {{ t('CRM.DEAL_DETAIL.TABS.TASKS') }}
        </router-link>
      </article>
      <Button
        v-if="contactId"
        sm
        faded
        icon="i-lucide-plus"
        :is-loading="isCreating"
        :label="t('CONVERSATION_DEALS.CREATE')"
        class="justify-center w-full"
        @click="createDeal"
      />
    </template>
  </div>
</template>
