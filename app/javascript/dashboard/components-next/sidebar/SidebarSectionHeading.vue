<script setup>
import { computed } from 'vue';
import { useSidebarContext } from './provider';

// A quiet heading over a group of menu entries. It only shows when at least
// one entry under it is visible to this person, and turns into a thin rule
// when the sidebar is collapsed to icons.
const props = defineProps({
  label: { type: String, required: true },
  items: { type: Array, default: () => [] },
});

const { isAllowed, isCollapsed } = useSidebarContext();

const canSeeItem = item => {
  if (item.children?.length) {
    return item.children.some(child =>
      child.children?.length
        ? child.children.some(sub => sub.to && isAllowed(sub.to))
        : child.to && isAllowed(child.to)
    );
  }
  return Boolean(item.to) && isAllowed(item.to);
};

const isVisible = computed(() => props.items.some(canSeeItem));
</script>

<template>
  <li v-if="isVisible && isCollapsed" aria-hidden="true" class="w-6 my-1">
    <hr class="border-n-weak" />
  </li>
  <li
    v-else-if="isVisible"
    class="px-2 pt-3 pb-0.5 text-xs font-medium select-none text-n-slate-10"
  >
    {{ label }}
  </li>
</template>
