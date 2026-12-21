<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';

const props = defineProps({
  attribute: { type: Object, required: true },
  isEditingView: Boolean,
});

const emit = defineEmits(['update', 'delete']);
const { t } = useI18n();
const editor = ref(null);
const selected = ref([]);
const values = computed(() =>
  Array.isArray(props.attribute.value) ? props.attribute.value : []
);
const choices = computed(() => props.attribute.attributeValues || []);
const visibleChoices = computed(() => [
  ...new Set([...choices.value, ...values.value]),
]);

const open = () => {
  selected.value = [...values.value];
  editor.value.open();
};

const save = () => {
  emit('update', selected.value);
  editor.value.close();
};
</script>

<template>
  <div class="flex items-center min-w-0 gap-1">
    <Button
      variant="ghost"
      color="slate"
      size="sm"
      class="min-w-0"
      icon="i-lucide-list-checks"
      :aria-label="attribute.attributeDisplayName"
      @click="open"
    >
      <span class="truncate">
        {{
          values.join(', ') ||
          t('CONTACTS_LAYOUT.SIDEBAR.ATTRIBUTES.TRIGGER.INPUT')
        }}
      </span>
    </Button>
    <Button
      v-if="isEditingView && values.length"
      variant="ghost"
      color="slate"
      size="xs"
      icon="i-lucide-x"
      :aria-label="
        t('ATTRIBUTES_MGMT.CLEAR_VALUE', {
          name: attribute.attributeDisplayName,
        })
      "
      @click="emit('delete')"
    />
    <Dialog
      ref="editor"
      width="sm"
      overflow-y-auto
      :title="attribute.attributeDisplayName"
      :confirm-button-label="t('CRM.VIEWS.SAVE')"
      :disable-confirm-button="selected.some(value => !choices.includes(value))"
      @confirm="save"
    >
      <div class="flex flex-col gap-2">
        <label
          v-for="choice in visibleChoices"
          :key="choice"
          class="flex items-center min-h-8 gap-2 text-sm text-n-slate-12"
        >
          <input
            v-model="selected"
            type="checkbox"
            :value="choice"
            :disabled="!choices.includes(choice) && !selected.includes(choice)"
          />
          {{ choice }}
        </label>
      </div>
    </Dialog>
  </div>
</template>
