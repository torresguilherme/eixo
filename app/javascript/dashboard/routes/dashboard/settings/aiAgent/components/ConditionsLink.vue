<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import { useCommercialRulesStore } from 'dashboard/stores/catalog/commercialRules';

// The way from the documents to the conditions found in them.
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const store = useCommercialRulesStore();
const loaded = ref(false);
const waiting = computed(() => store.byStatus(['suggested']).length);

onMounted(async () => {
  try {
    await store.get();
    loaded.value = true;
  } catch {
    // Without the catalog there is nothing to link to.
  }
});
</script>

<template>
  <RouterLink
    v-if="loaded"
    :to="accountScopedRoute('catalog_rules_index')"
    class="flex items-center justify-between gap-4 p-3 text-sm border rounded-lg border-n-weak hover:bg-n-alpha-1"
  >
    <span class="min-w-0">
      <span class="block font-medium text-n-slate-12">
        {{ t('AI_AGENT.CONDITIONS.TITLE') }}
      </span>
      <span class="block text-n-slate-11">
        {{ t('AI_AGENT.CONDITIONS.HELP') }}
      </span>
    </span>
    <span class="flex items-center gap-2 shrink-0 text-n-slate-11">
      <span v-if="waiting" class="text-n-amber-11">
        {{ t('AI_AGENT.CONDITIONS.REVIEW', { count: waiting }) }}
      </span>
      <span
        class="i-lucide-chevron-right size-4 rtl:rotate-180"
        aria-hidden="true"
      />
    </span>
  </RouterLink>
</template>
