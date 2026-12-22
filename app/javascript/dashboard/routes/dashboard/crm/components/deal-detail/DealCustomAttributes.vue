<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { humanizeDealAttribute } from 'dashboard/helper/crm/dealFormatters';
import ListAttribute from 'dashboard/components-next/CustomAttributes/ListAttribute.vue';
import MultiListAttribute from 'dashboard/components-next/CustomAttributes/MultiListAttribute.vue';
import CheckboxAttribute from 'dashboard/components-next/CustomAttributes/CheckboxAttribute.vue';
import DateAttribute from 'dashboard/components-next/CustomAttributes/DateAttribute.vue';
import OtherAttribute from 'dashboard/components-next/CustomAttributes/OtherAttribute.vue';

const props = defineProps({
  deal: { type: Object, required: true },
});

const { t } = useI18n();
const store = useCrmDealsStore();
const attributes = useMapGetter('attributes/getDealAttributes');
const revision = ref(0);
const values = computed(() => props.deal.customAttributes || {});
const defined = computed(() =>
  attributes.value.map(attribute => ({
    ...attribute,
    value: values.value[attribute.attributeKey] ?? '',
  }))
);
const legacy = computed(() => {
  const keys = new Set(defined.value.map(attribute => attribute.attributeKey));
  return Object.entries(values.value).filter(
    ([key, value]) => !keys.has(key) && value !== null
  );
});
const editors = {
  list: ListAttribute,
  multi_list: MultiListAttribute,
  date: DateAttribute,
  checkbox: CheckboxAttribute,
};

const update = async (key, value) => {
  try {
    await store.update({
      id: props.deal.id,
      customAttributes: { [key]: value },
    });
    useAlert(t('CRM.DEAL_DETAIL.UPDATE_SUCCESS'));
  } catch (error) {
    revision.value += 1;
    useAlert(error.message || t('CRM.FORM.SAVE_ERROR'));
  }
};
</script>

<template>
  <section v-if="defined.length || legacy.length" class="mt-6">
    <h4 class="mb-3 text-sm font-medium text-n-slate-12">
      {{ t('CRM.DEAL_DETAIL.FIELDS.CUSTOM_ATTRIBUTES') }}
    </h4>
    <dl class="grid grid-cols-1 gap-x-8 gap-y-3 sm:grid-cols-2 lg:grid-cols-3">
      <div
        v-for="attribute in defined"
        :key="attribute.id"
        class="flex flex-col min-w-0 gap-1 group/attribute"
      >
        <dt class="text-xs text-n-slate-11">
          {{ attribute.attributeDisplayName }}
        </dt>
        <dd class="min-w-0 mb-0">
          <component
            :is="editors[attribute.attributeDisplayType] || OtherAttribute"
            :key="`${revision}-${JSON.stringify(attribute.value)}`"
            :attribute="attribute"
            v-bind="
              attribute.attributeDisplayType === 'date'
                ? { dateOnly: true }
                : {}
            "
            is-editing-view
            @update="update(attribute.attributeKey, $event)"
            @delete="update(attribute.attributeKey, null)"
          />
        </dd>
      </div>
      <div
        v-for="[key, value] in legacy"
        :key="key"
        class="flex flex-col gap-1"
      >
        <dt class="text-xs text-n-slate-11">
          {{ humanizeDealAttribute(key) }}
        </dt>
        <dd class="mb-0 text-sm break-words text-n-slate-12">{{ value }}</dd>
      </div>
    </dl>
  </section>
</template>
