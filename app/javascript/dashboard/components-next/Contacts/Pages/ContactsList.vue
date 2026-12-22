<script setup>
import { ref, computed } from 'vue';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import { useI18n } from 'vue-i18n';
import { useRouter, useRoute } from 'vue-router';
import {
  DuplicateContactException,
  ExceptionWithMessage,
} from 'shared/helpers/CustomErrors';
import ContactsCard from 'dashboard/components-next/Contacts/ContactsCard/ContactsCard.vue';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import RecordTableLink from 'dashboard/components-next/table/RecordTableLink.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import { formatFieldValue } from 'dashboard/helper/crm/tableColumns';

const props = defineProps({
  contacts: { type: Array, required: true },
  columns: { type: Array, default: null },
  selectedContactIds: {
    type: Array,
    default: () => [],
  },
});

const emit = defineEmits(['toggleContact']);

const { t } = useI18n();
const store = useStore();
const router = useRouter();
const route = useRoute();

const uiFlags = useMapGetter('contacts/getUIFlags');
const isUpdating = computed(() => uiFlags.value.isUpdating);
const expandedCardId = ref(null);

const selectedIdsSet = computed(() => new Set(props.selectedContactIds || []));

const updateContact = async updatedData => {
  try {
    await store.dispatch('contacts/update', {
      ...updatedData,
      resolveLegacyCompany: true,
    });
    useAlert(t('CONTACTS_LAYOUT.CARD.EDIT_DETAILS_FORM.SUCCESS_MESSAGE'));
  } catch (error) {
    const i18nPrefix = 'CONTACTS_LAYOUT.CARD.EDIT_DETAILS_FORM.FORM';
    if (error instanceof DuplicateContactException) {
      if (error.data.includes('email')) {
        useAlert(t(`${i18nPrefix}.EMAIL_ADDRESS.DUPLICATE`));
      } else if (error.data.includes('phone_number')) {
        useAlert(t(`${i18nPrefix}.PHONE_NUMBER.DUPLICATE`));
      }
    } else if (error instanceof ExceptionWithMessage) {
      useAlert(error.data);
    } else {
      useAlert(t(`${i18nPrefix}.ERROR_MESSAGE`));
    }
  }
};

const contactRoute = id => {
  const routeTypes = {
    contacts_dashboard_segments_index: ['contacts_edit_segment', 'segmentId'],
    contacts_dashboard_labels_index: ['contacts_edit_label', 'label'],
  };
  const [name, paramKey] = routeTypes[route.name] || ['contacts_edit'];
  const params = {
    contactId: id,
    ...(paramKey && { [paramKey]: route.params[paramKey] }),
  };

  return { name, params, query: route.query };
};

const onClickViewDetails = id => router.push(contactRoute(id));

const toggleExpanded = id => {
  expandedCardId.value = expandedCardId.value === id ? null : id;
};

const isSelected = id => selectedIdsSet.value.has(id);

const handleSelect = (id, value) => {
  emit('toggleContact', { id, value });
};

const columnValue = (contact, column) =>
  formatFieldValue(
    column.attributeKey
      ? contact.customAttributes?.[column.attributeKey]
      : (contact[column.key] ?? contact.additionalAttributes?.[column.key])
  );
</script>

<template>
  <RecordTable v-if="columns" :label="t('CONTACTS_LAYOUT.HEADER.TITLE')">
    <thead>
      <tr>
        <th class="w-8" />
        <th
          v-for="column in columns"
          :key="column.key"
          class="text-start whitespace-nowrap"
        >
          {{ column.label }}
        </th>
        <th class="w-8" />
      </tr>
    </thead>
    <tbody>
      <template v-for="contact in contacts" :key="contact.id">
        <tr>
          <td>
            <input
              type="checkbox"
              :checked="isSelected(contact.id)"
              :aria-label="contact.name || contact.email"
              @change="handleSelect(contact.id, $event.target.checked)"
            />
          </td>
          <td v-for="column in columns" :key="column.key">
            <RecordTableLink
              v-if="column.key === 'name'"
              :to="contactRoute(contact.id)"
              class="min-w-24"
            >
              {{ contact.name || contact.email }}
            </RecordTableLink>
            <span
              v-else
              class="block max-w-48 truncate text-n-slate-11"
              :title="columnValue(contact, column)"
            >
              {{ columnValue(contact, column) }}
            </span>
          </td>
          <td>
            <Button
              size="sm"
              variant="ghost"
              color="slate"
              icon="i-lucide-pencil"
              :aria-label="
                t('ATTRIBUTES_MGMT.EDIT_VALUE', {
                  name: contact.name || contact.email,
                })
              "
              :aria-expanded="expandedCardId === contact.id"
              @click="toggleExpanded(contact.id)"
            />
          </td>
        </tr>
        <tr v-if="expandedCardId === contact.id">
          <td :colspan="columns.length + 2">
            <ContactsCard
              :id="contact.id"
              :name="contact.name"
              :email="contact.email"
              :company-id="contact.companyId"
              :thumbnail="contact.thumbnail"
              :phone-number="contact.phoneNumber"
              :additional-attributes="contact.additionalAttributes"
              :availability-status="contact.availabilityStatus"
              :is-updating="isUpdating"
              is-expanded
              @toggle="toggleExpanded(contact.id)"
              @update-contact="updateContact"
              @show-contact="onClickViewDetails"
            />
          </td>
        </tr>
      </template>
    </tbody>
  </RecordTable>
  <div v-else class="flex flex-col gap-2">
    <div v-for="contact in contacts" :key="contact.id" class="relative">
      <ContactsCard
        :id="contact.id"
        :name="contact.name"
        :email="contact.email"
        :company-id="contact.companyId"
        :thumbnail="contact.thumbnail"
        :phone-number="contact.phoneNumber"
        :additional-attributes="contact.additionalAttributes"
        :availability-status="contact.availabilityStatus"
        :is-expanded="expandedCardId === contact.id"
        :is-updating="isUpdating"
        selectable
        :is-selected="isSelected(contact.id)"
        @toggle="toggleExpanded(contact.id)"
        @update-contact="updateContact"
        @show-contact="onClickViewDetails"
        @select="value => handleSelect(contact.id, value)"
      />
    </div>
  </div>
</template>
