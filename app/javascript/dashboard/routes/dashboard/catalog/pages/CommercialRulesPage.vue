<script setup>
import { computed, nextTick, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useListLoad } from 'dashboard/composables/useListLoad';
import { useCatalogCategoriesStore } from 'dashboard/stores/catalog/categories';
import { useCatalogProductsStore } from 'dashboard/stores/catalog/products';
import { useCommercialRulesStore } from 'dashboard/stores/catalog/commercialRules';
import Button from 'dashboard/components-next/button/Button.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import ListLoadError from 'dashboard/components-next/page/ListLoadError.vue';
import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ModuleSearchField from 'dashboard/components-next/page/ModuleSearchField.vue';
import ModuleToolbar from 'dashboard/components-next/page/ModuleToolbar.vue';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import RuleReview from '../components/RuleReview.vue';
import RuleSimulator from '../components/RuleSimulator.vue';

const { t, locale } = useI18n();
const { isAdmin } = useAdmin();
const { isPending, loadError, load } = useListLoad();
const store = useCommercialRulesStore();
const productsStore = useCatalogProductsStore();
const categoriesStore = useCatalogCategoriesStore();

const search = ref('');
const showClosed = ref(false);
const selected = ref(null);
const trying = ref(null);
const publishError = ref('');
const scanning = ref(false);
const reviewPanel = ref(null);
const simulatorPanel = ref(null);

const SCAN_WAIT_MS = 4000;

// In the order in which someone has something to do about them.
const STAGES = [
  { key: 'REVIEW', statuses: ['suggested'] },
  { key: 'DRAFT', statuses: ['draft'] },
  { key: 'READY', statuses: ['confirmed'] },
  { key: 'IN_FORCE', statuses: ['published'] },
  { key: 'CLOSED', statuses: ['disabled', 'rejected', 'archived'] },
];

const plain = text =>
  (text || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLocaleLowerCase(locale.value.replace('_', '-'));
const matches = rule =>
  plain(
    [rule.name, rule.sentence, rule.source.text, rule.source.title].join(' ')
  ).includes(plain(search.value.trim()));

const stages = computed(() =>
  STAGES.map(stage => ({
    ...stage,
    rules: store.byStatus(stage.statuses).filter(matches),
  })).filter(({ rules }) => rules.length)
);
const ready = computed(() => store.byStatus(['confirmed']));
const hasUnpublished = computed(
  () => store.byStatus(['draft', 'confirmed']).length > 0
);

const fetchRecords = () =>
  load(() =>
    Promise.all([store.get(), productsStore.get(), categoriesStore.get()])
  );
onMounted(fetchRecords);

const open = rule => {
  selected.value = rule;
  reviewPanel.value?.open();
};
const simulate = rule => {
  reviewPanel.value?.close();
  const [productId = null] = rule?.terms.scope?.products || [];
  trying.value = { productId, withUnpublished: rule?.status !== 'published' };
  if (!rule) trying.value.withUnpublished = false;
  nextTick(() => simulatorPanel.value?.open());
};
// A document brings several suggestions: the next one follows the one just decided.
const next = before => {
  const [following] = store.byStatus(['suggested']);
  if (before?.status === 'suggested' && following) selected.value = following;
  else reviewPanel.value?.close();
};
// The reading runs in the background; the list is read again shortly after.
const scan = async () => {
  scanning.value = true;
  try {
    await store.scan();
    useAlert(t('CATALOG.RULES.SCANNING'));
    window.setTimeout(async () => {
      await store.get().catch(() => {});
      scanning.value = false;
    }, SCAN_WAIT_MS);
  } catch (error) {
    scanning.value = false;
    useAlert(error.message || t('CATALOG.RULES.SAVE_ERROR'));
  }
};
const publish = async () => {
  publishError.value = '';
  try {
    await store.publish(ready.value);
    useAlert(t('CATALOG.RULES.PUBLISHED'));
  } catch (error) {
    publishError.value = error.message || t('CATALOG.RULES.SAVE_ERROR');
    if (error.stale) store.get().catch(() => {});
  }
};
</script>

<template>
  <ModulePageLayout
    :title="t('CATALOG.RULES.TITLE')"
    :subtitle="t('CATALOG.RULES.SUBTITLE')"
  >
    <template #actions>
      <Button
        size="sm"
        variant="outline"
        color="slate"
        :label="t('CATALOG.RULES.SIMULATE')"
        @click="simulate(null)"
      />
      <Button
        v-if="isAdmin"
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CATALOG.RULES.NEW')"
        @click="open(null)"
      />
    </template>

    <div v-if="isPending" class="flex items-center justify-center h-full">
      <Spinner />
    </div>
    <ListLoadError
      v-else-if="loadError"
      :error="loadError"
      @retry="fetchRecords"
    />
    <EmptyStateLayout
      v-else-if="!store.records.length"
      :title="t('CATALOG.RULES.EMPTY')"
      :subtitle="t('CATALOG.RULES.EMPTY_SUBTITLE')"
      icon="i-lucide-scroll-text"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          v-if="isAdmin"
          color="blue"
          :label="t('CATALOG.RULES.NEW')"
          @click="open(null)"
        />
        <Button
          v-if="isAdmin"
          variant="outline"
          color="slate"
          size="md"
          :is-loading="scanning"
          :label="t('CATALOG.RULES.SCAN')"
          @click="scan"
        />
      </template>
    </EmptyStateLayout>

    <template v-else>
      <ModuleToolbar>
        <ModuleSearchField
          v-model="search"
          :label="t('COMBOBOX.SEARCH_PLACEHOLDER')"
          :placeholder="t('COMBOBOX.SEARCH_PLACEHOLDER')"
          class="w-full sm:w-64"
        />
        <Button
          v-if="isAdmin"
          variant="ghost"
          color="slate"
          size="sm"
          :is-loading="scanning"
          :label="t('CATALOG.RULES.SCAN')"
          @click="scan"
        />
      </ModuleToolbar>
      <EmptyStateLayout
        v-if="!stages.length"
        :title="t('GENERAL.EMPTY_FILTERED.TITLE')"
        :subtitle="t('GENERAL.EMPTY_FILTERED.SUBTITLE')"
        icon="i-lucide-search-x"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            variant="faded"
            color="slate"
            :label="t('GENERAL.EMPTY_FILTERED.CLEAR')"
            @click="search = ''"
          />
        </template>
      </EmptyStateLayout>
      <div class="grid gap-8 px-4 py-5 sm:px-6">
        <section v-for="stage in stages" :key="stage.key">
          <header
            class="flex flex-wrap items-center justify-between gap-3 pb-2 border-b border-n-weak"
          >
            <div class="min-w-0">
              <h2 class="m-0 text-sm font-medium text-n-slate-12">
                {{ t(`CATALOG.RULES.STAGES.${stage.key}.TITLE`) }}
                <span class="font-normal tabular-nums text-n-slate-11">
                  {{ stage.rules.length }}
                </span>
              </h2>
              <p class="m-0 mt-0.5 text-sm text-n-slate-11">
                {{ t(`CATALOG.RULES.STAGES.${stage.key}.HELP`) }}
              </p>
            </div>
            <Button
              v-if="stage.key === 'READY' && isAdmin"
              size="sm"
              color="blue"
              :is-loading="store.saving"
              :label="
                t(
                  'CATALOG.RULES.PUBLISH',
                  { count: ready.length },
                  ready.length
                )
              "
              @click="publish"
            />
            <Button
              v-if="stage.key === 'CLOSED'"
              size="sm"
              variant="ghost"
              color="slate"
              :aria-expanded="showClosed"
              :label="
                t(showClosed ? 'CATALOG.RULES.HIDE' : 'CATALOG.RULES.SHOW')
              "
              @click="showClosed = !showClosed"
            />
          </header>
          <p
            v-if="stage.key === 'READY' && publishError"
            role="alert"
            class="m-0 mt-2 text-sm text-n-ruby-11"
          >
            {{ publishError }}
          </p>
          <ul
            v-if="stage.key !== 'CLOSED' || showClosed"
            class="p-0 m-0 list-none divide-y divide-n-weak"
          >
            <li v-for="rule in stage.rules" :key="rule.id">
              <button
                type="button"
                class="grid w-full gap-1 py-3 sm:px-2 sm:-mx-2 text-start rounded-lg hover:bg-n-alpha-1 focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand sm:grid-cols-[minmax(0,1fr)_auto] sm:gap-6"
                @click="open(rule)"
              >
                <span class="min-w-0">
                  <span class="block text-sm font-medium text-n-slate-12">
                    {{ rule.name || t('CATALOG.RULES.UNNAMED') }}
                  </span>
                  <span
                    class="block mt-0.5 text-sm break-words line-clamp-2 text-n-slate-11"
                  >
                    {{ rule.sentence || rule.source.text }}
                  </span>
                  <span
                    v-if="rule.clashes.length"
                    class="block mt-1 text-sm text-n-ruby-11"
                  >
                    {{
                      t('CATALOG.RULES.REVIEW.CLASHES', {
                        names: rule.clashes.join(', '),
                      })
                    }}
                  </span>
                  <span
                    v-if="rule.sourceChanged"
                    class="block mt-1 text-sm text-n-amber-11"
                  >
                    {{ t('CATALOG.RULES.REVIEW.SOURCE_CHANGED') }}
                  </span>
                </span>
                <span
                  class="flex flex-wrap text-sm gap-x-3 sm:flex-col sm:items-end text-n-slate-11"
                >
                  <span v-if="rule.kind">
                    {{ t(`CATALOG.RULES.KINDS.${rule.kind.toUpperCase()}`) }}
                  </span>
                  <span v-if="!rule.sentence" class="text-n-amber-11">
                    {{ t('CATALOG.RULES.INCOMPLETE') }}
                  </span>
                  <span v-else-if="rule.inForce && rule.status !== 'published'">
                    {{ t('CATALOG.RULES.REPLACES') }}
                  </span>
                </span>
              </button>
            </li>
          </ul>
        </section>
      </div>
    </template>

    <SidePanel
      ref="reviewPanel"
      width="xl"
      trap-focus
      :title="
        selected?.name ||
        t(selected ? 'CATALOG.RULES.UNNAMED' : 'CATALOG.RULES.NEW')
      "
    >
      <RuleReview
        :rule="selected"
        :products="productsStore.getProducts"
        :categories="categoriesStore.getCategories"
        :can-edit="isAdmin"
        @close="reviewPanel?.close()"
        @done="next"
        @simulate="simulate"
      />
    </SidePanel>
    <SidePanel
      ref="simulatorPanel"
      width="xl"
      trap-focus
      :title="t('CATALOG.RULES.SIMULATOR.TITLE')"
    >
      <RuleSimulator
        v-bind="trying"
        :products="productsStore.getProducts"
        :has-unpublished="hasUnpublished"
      />
    </SidePanel>
  </ModulePageLayout>
</template>
