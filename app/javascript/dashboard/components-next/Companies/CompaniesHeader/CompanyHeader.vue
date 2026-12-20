<script setup>
import Button from 'dashboard/components-next/button/Button.vue';
import ModulePageHeader from 'dashboard/components-next/page/ModulePageHeader.vue';
import ModuleSearchField from 'dashboard/components-next/page/ModuleSearchField.vue';
import ModuleToolbar from 'dashboard/components-next/page/ModuleToolbar.vue';
import CompanySortMenu from './components/CompanySortMenu.vue';

defineProps({
  showSearch: { type: Boolean, default: true },
  searchValue: { type: String, default: '' },
  headerTitle: { type: String, required: true },
  activeSort: { type: String, default: 'last_activity_at' },
  activeOrdering: { type: String, default: '' },
});

const emit = defineEmits(['search', 'update:sort', 'create']);
</script>

<template>
  <ModulePageHeader :title="headerTitle">
    <template #actions>
      <Button
        size="sm"
        icon="i-lucide-plus"
        :label="$t('COMPANIES.ACTIONS.CREATE')"
        @click="emit('create')"
      />
    </template>
  </ModulePageHeader>
  <ModuleToolbar class="z-20">
    <ModuleSearchField
      v-if="showSearch"
      :model-value="searchValue"
      :label="$t('COMPANIES.SEARCH_PLACEHOLDER')"
      :placeholder="$t('COMPANIES.SEARCH_PLACEHOLDER')"
      class="flex-1 basis-24 max-w-64"
      @update:model-value="emit('search', $event)"
    />
    <CompanySortMenu
      :active-sort="activeSort"
      :active-ordering="activeOrdering"
      @update:sort="emit('update:sort', $event)"
    />
  </ModuleToolbar>
</template>
