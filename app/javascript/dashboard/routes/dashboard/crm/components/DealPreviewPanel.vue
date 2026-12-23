<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useMapGetter } from 'dashboard/composables/store';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import DealStatusBadge from './DealStatusBadge.vue';
import DealNextStep from './deal-detail/DealNextStep.vue';
import CommercialTab from './deal-detail/CommercialTab.vue';

const { t } = useI18n();
const { accountId, accountScopedRoute } = useAccount();
const getFeature = useMapGetter('accounts/isFeatureEnabledonAccount');
const dealsStore = useCrmDealsStore();
const panel = ref(null);
const queue = ref([]);
const position = ref(0);
const fullDealQuery = ref({});
// Proposals and payments are the next step of most deals: the section opens
// expanded (one small request per previewed deal) and can be collapsed.
const showCommercial = ref(true);

const deal = computed(() =>
  dealsStore.getDealById(queue.value[position.value])
);
const conversationId = computed(
  () => deal.value?.boardInsights?.lastConversation?.id
);
const showProposals = computed(() =>
  getFeature.value(accountId.value, FEATURE_FLAGS.PROPOSALS)
);
const showPix = computed(() =>
  getFeature.value(accountId.value, FEATURE_FLAGS.PIX)
);
const { canViewFinance } = useFinanceAccess();
const showFinance = computed(
  () =>
    canViewFinance.value &&
    getFeature.value(accountId.value, FEATURE_FLAGS.FINANCE)
);

const open = (record, visibleDeals, query = {}) => {
  queue.value = visibleDeals.map(item => item.id);
  position.value = queue.value.indexOf(record.id);
  fullDealQuery.value = query;
  showCommercial.value = true;
  panel.value?.open();
};

const select = offset => {
  position.value += offset;
  showCommercial.value = true;
};

defineExpose({ open });
</script>

<template>
  <SidePanel
    ref="panel"
    width="xl"
    trap-focus
    :title="deal?.name || t('CRM.PREVIEW.TITLE')"
  >
    <template #header>
      <div v-if="deal" class="min-w-0">
        <p
          v-if="deal.pipelineStage?.name"
          class="mb-1 text-xs font-medium text-n-slate-11"
        >
          {{ deal.pipelineStage.name }}
        </p>
        <h2
          class="mb-0 text-lg font-semibold tracking-tight break-words text-n-slate-12"
        >
          {{ deal.name }}
        </h2>
      </div>
    </template>
    <template #header-actions>
      <Button
        v-if="queue.length > 1"
        size="sm"
        variant="ghost"
        color="slate"
        icon="i-lucide-chevron-up"
        :aria-label="t('CRM.PREVIEW.PREVIOUS')"
        :disabled="position === 0"
        @click="select(-1)"
      />
      <Button
        v-if="queue.length > 1"
        size="sm"
        variant="ghost"
        color="slate"
        icon="i-lucide-chevron-down"
        :aria-label="t('CRM.PREVIEW.NEXT')"
        :disabled="position === queue.length - 1"
        @click="select(1)"
      />
    </template>
    <div v-if="deal" class="flex flex-col gap-5">
      <div class="flex flex-wrap items-center gap-3">
        <strong
          class="text-xl font-semibold tabular-nums tracking-tight text-n-slate-12"
        >
          {{ formatDealValue(deal.value, deal.currency) }}
        </strong>
        <DealStatusBadge :status="deal.status" />
      </div>
      <dl
        class="grid min-w-0 grid-cols-2 gap-4 px-0 pb-4 mb-0 border-b border-n-weak"
      >
        <div class="min-w-0">
          <dt class="text-xs text-n-slate-11">
            {{ t('CRM.DEAL_DETAIL.FIELDS.CONTACT') }}
          </dt>
          <dd class="mb-0 text-sm break-words text-n-slate-12">
            {{
              deal.contact?.name ||
              deal.company?.name ||
              t('CRM.PREVIEW.NO_CONTACT')
            }}
          </dd>
        </div>
        <div class="min-w-0">
          <dt class="text-xs text-n-slate-11">
            {{ t('CRM.DEAL_DETAIL.FIELDS.OWNER') }}
          </dt>
          <dd class="flex items-center gap-1.5 mb-0 text-sm text-n-slate-12">
            <Avatar
              v-if="deal.assignee"
              :name="deal.assignee.name"
              :src="deal.assignee.thumbnail"
              :size="20"
              rounded-full
            />
            <span class="min-w-0 break-words">{{
              deal.assignee?.name || t('CRM.COMMON.UNASSIGNED')
            }}</span>
          </dd>
        </div>
      </dl>
      <DealNextStep :deal-id="deal.id" />
      <section v-if="showProposals || showPix" class="flex flex-col gap-3">
        <button
          type="button"
          :aria-expanded="showCommercial"
          class="flex items-center justify-between w-full gap-2 py-2 text-sm font-medium text-start text-n-slate-12"
          @click="showCommercial = !showCommercial"
        >
          {{ t('CRM.DEAL_DETAIL.TABS.COMMERCIAL') }}
          <span
            class="size-4"
            :class="
              showCommercial ? 'i-lucide-chevron-up' : 'i-lucide-chevron-down'
            "
          />
        </button>
        <CommercialTab
          v-if="showCommercial"
          :key="deal.id"
          :deal-id="deal.id"
          :show-proposals="showProposals"
          :show-pix="showPix"
          :show-finance="showFinance"
        />
      </section>
    </div>
    <template #footer>
      <div
        v-if="deal"
        class="flex flex-wrap items-center justify-between gap-2"
      >
        <router-link
          class="inline-flex items-center gap-2 px-3 py-2 text-sm font-medium border rounded-lg border-n-weak text-n-slate-12 hover:bg-n-alpha-1"
          :to="
            accountScopedRoute(
              'crm_deal_detail_index',
              { dealId: deal.id },
              fullDealQuery
            )
          "
        >
          {{ t('CRM.PREVIEW.OPEN_FULL') }}
          <span class="i-lucide-arrow-up-right size-4" />
        </router-link>
        <router-link
          v-if="conversationId"
          :to="
            accountScopedRoute('inbox_conversation', {
              conversation_id: conversationId,
            })
          "
          class="inline-flex items-center gap-2 px-3 py-2 text-sm font-medium rounded-lg text-n-blue-11 hover:bg-n-alpha-1"
        >
          {{ t('CRM.PREVIEW.OPEN_CONVERSATION') }}
        </router-link>
      </div>
    </template>
  </SidePanel>
</template>
