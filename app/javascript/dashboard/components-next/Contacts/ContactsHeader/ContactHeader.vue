<script setup>
import Button from 'dashboard/components-next/button/Button.vue';
import ModulePageHeader from 'dashboard/components-next/page/ModulePageHeader.vue';
import ModuleToolbar from 'dashboard/components-next/page/ModuleToolbar.vue';
import ModuleSearchField from 'dashboard/components-next/page/ModuleSearchField.vue';
import ContactSortMenu from './components/ContactSortMenu.vue';
import ContactMoreActions from './components/ContactMoreActions.vue';
import ComposeConversation from 'dashboard/components-next/NewConversation/ComposeConversation.vue';

defineProps({
  showSearch: { type: Boolean, default: true },
  searchValue: { type: String, default: '' },
  headerTitle: { type: String, required: true },
  buttonLabel: { type: String, default: '' },
  activeSort: { type: String, default: 'last_activity_at' },
  activeOrdering: { type: String, default: '' },
  isSegmentsView: { type: Boolean, default: false },
  canEditSegment: { type: Boolean, default: true },
  hasActiveFilters: { type: Boolean, default: false },
  isLabelView: { type: Boolean, default: false },
  isActiveView: { type: Boolean, default: false },
});

const emit = defineEmits([
  'search',
  'filter',
  'update:sort',
  'add',
  'import',
  'export',
  'createSegment',
  'editSegment',
  'duplicateSegment',
  'deleteSegment',
]);
</script>

<template>
  <ModulePageHeader :title="headerTitle">
    <template #actions>
      <Button
        :label="
          $t('CONTACTS_LAYOUT.HEADER.ACTIONS.CONTACT_CREATION.ADD_CONTACT')
        "
        icon="i-lucide-plus"
        color="slate"
        variant="outline"
        size="sm"
        @click="emit('add')"
      />
      <ComposeConversation>
        <template #trigger>
          <Button :label="buttonLabel" size="sm" />
        </template>
      </ComposeConversation>
    </template>
  </ModulePageHeader>
  <ModuleToolbar class="z-20">
    <ModuleSearchField
      v-if="showSearch"
      :model-value="searchValue"
      :label="$t('CONTACTS_LAYOUT.HEADER.SEARCH_TITLE')"
      :placeholder="$t('CONTACTS_LAYOUT.HEADER.SEARCH_PLACEHOLDER')"
      class="flex-1 basis-24 max-w-64"
      @update:model-value="emit('search', $event)"
    />
    <div
      v-if="
        !isLabelView && !isActiveView && (!isSegmentsView || canEditSegment)
      "
    >
      <Button
        id="toggleContactsFilterButton"
        :icon="isSegmentsView ? 'i-lucide-pen-line' : 'i-lucide-list-filter'"
        :aria-label="
          isSegmentsView
            ? $t('CONTACTS_LAYOUT.FILTER.EDIT_SEGMENT')
            : $t('CONTACTS_LAYOUT.FILTER.TITLE')
        "
        color="slate"
        size="sm"
        class="relative w-8"
        variant="ghost"
        @click="emit('filter')"
      >
        <div
          v-if="hasActiveFilters && !isSegmentsView"
          class="absolute top-0 end-0 w-2 h-2 rounded-full bg-n-brand"
        />
      </Button>
      <slot name="filter" />
    </div>
    <Button
      v-if="!searchValue && !isSegmentsView && !isLabelView && !isActiveView"
      icon="i-lucide-save"
      :aria-label="
        $t('CONTACTS_LAYOUT.HEADER.ACTIONS.FILTERS.CREATE_SEGMENT.CONFIRM')
      "
      color="slate"
      size="sm"
      variant="ghost"
      @click="emit('createSegment')"
    />
    <Button
      v-if="isSegmentsView && canEditSegment"
      icon="i-lucide-settings-2"
      :aria-label="$t('CRM.VIEWS.EDIT')"
      color="slate"
      size="sm"
      variant="ghost"
      @click="emit('editSegment')"
    />
    <Button
      v-if="isSegmentsView"
      icon="i-lucide-copy"
      :aria-label="$t('CRM.VIEWS.DUPLICATE')"
      color="slate"
      size="sm"
      variant="ghost"
      @click="emit('duplicateSegment')"
    />
    <Button
      v-if="isSegmentsView && canEditSegment"
      icon="i-lucide-trash"
      :aria-label="
        $t('CONTACTS_LAYOUT.HEADER.ACTIONS.FILTERS.DELETE_SEGMENT.TITLE')
      "
      color="slate"
      size="sm"
      variant="ghost"
      @click="emit('deleteSegment')"
    />
    <ContactSortMenu
      :active-sort="activeSort"
      :active-ordering="activeOrdering"
      @update:sort="emit('update:sort', $event)"
    />
    <ContactMoreActions @import="emit('import')" @export="emit('export')" />
  </ModuleToolbar>
</template>
