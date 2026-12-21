<script setup>
import { ref, computed, unref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import { useRoute, useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { saveExportDraft } from 'dashboard/routes/dashboard/settings/data/exportDraft';
import filterQueryGenerator from 'dashboard/helper/filterQueryGenerator';
import contactFilterItems from 'dashboard/routes/dashboard/contacts/contactFilterItems';
import {
  DuplicateContactException,
  ExceptionWithMessage,
} from 'shared/helpers/CustomErrors';
import { generateValuesForEditCustomViews } from 'dashboard/helper/customViewsHelper';
import countries from 'shared/constants/countries';
import {
  useCamelCase,
  useSnakeCase,
} from 'dashboard/composables/useTransformKeys';

import ContactsHeader from 'dashboard/components-next/Contacts/ContactsHeader/ContactHeader.vue';
import CreateNewContactDialog from 'dashboard/components-next/Contacts/ContactsForm/CreateNewContactDialog.vue';
import SavedViewDialog from 'dashboard/components-next/filter/SavedViewDialog.vue';
import DeleteSegmentDialog from 'dashboard/components-next/Contacts/ContactsForm/DeleteSegmentDialog.vue';
import ContactsFilter from 'dashboard/components-next/filter/ContactsFilter.vue';
import { usePageCommands } from 'dashboard/modules/command-bar/composables/usePageCommands';
import { usePolicy } from 'dashboard/composables/usePolicy';

const props = defineProps({
  showSearch: { type: Boolean, default: true },
  searchValue: { type: String, default: '' },
  activeSort: { type: String, default: 'last_activity_at' },
  activeOrdering: { type: String, default: '' },
  headerTitle: { type: String, default: '' },
  segmentsId: { type: [String, Number], default: 0 },
  activeSegment: { type: Object, default: null },
  columnKeys: { type: Array, default: () => [] },
  hasAppliedFilters: { type: Boolean, default: false },
  isLabelView: { type: Boolean, default: false },
  isActiveView: { type: Boolean, default: false },
});

const emit = defineEmits([
  'update:sort',
  'search',
  'applyFilter',
  'clearFilters',
]);

const { t } = useI18n();
const { checkPermissions } = usePolicy();
const store = useStore();
const router = useRouter();
const route = useRoute();
const accountId = useMapGetter('getCurrentAccountId');

const createNewContactDialogRef = ref(null);
const savedViewDialog = ref(null);
const deleteSegmentDialogRef = ref(null);
const viewDraft = ref(null);
const segmentToDelete = ref(null);
const segmentToFilter = ref(null);
const viewsUiFlags = useMapGetter('customViews/getUIFlags');

const showFiltersModal = ref(false);
const appliedFilter = ref([]);

const appliedFilters = useMapGetter('contacts/getAppliedContactFiltersV4');
const contactAttributes = useMapGetter('attributes/getContactAttributes');
const labels = useMapGetter('labels/getLabels');
const hasActiveSegments = computed(
  () => props.activeSegment && props.segmentsId !== 0
);
const activeSegmentName = computed(() => props.activeSegment?.name);
const canEditSegment = computed(() => props.activeSegment?.editable !== false);
const currentSort = computed(
  () => `${props.activeOrdering}${props.activeSort}`
);

const openCreateNewContactDialog = () => {
  createNewContactDialogRef.value?.dialogRef.open();
};
const openContactImportDialog = () =>
  router.push({
    name: 'settings_data_imports',
    params: { accountId: accountId.value },
    query: { tab: 'import', action: 'import', source: 'csv' },
  });
const openContactExportDialog = () => {
  try {
    if (props.segmentsId && !props.activeSegment) {
      throw new Error('Unavailable segment');
    }
    const query =
      props.activeSegment?.query ||
      (props.hasAppliedFilters
        ? filterQueryGenerator(useSnakeCase(appliedFilters.value))
        : { payload: [] });
    const draft = saveExportDraft(accountId.value, {
      ...query,
      label: route.params.label || '',
      scope_name:
        props.activeSegment?.name ||
        (props.hasAppliedFilters
          ? t('DATA_EXPORTS.FILTERED_CONTACTS')
          : route.params.label || t('DATA_EXPORTS.ALL_CONTACTS')),
    });
    router.push({
      name: 'settings_data_imports',
      params: { accountId: accountId.value },
      query: { tab: 'export', action: 'export', draft },
    });
  } catch {
    useAlert(t('DATA_EXPORTS.DRAFT_UNAVAILABLE'));
  }
};
const openSavedViewDialog = mode => {
  const view = props.activeSegment;
  viewDraft.value = { mode, view };
  const editing = mode === 'edit';
  const copying = mode === 'copy';
  let title = t('CRM.VIEWS.SAVE_CURRENT');
  if (editing) title = t('CRM.VIEWS.EDIT');
  if (copying) title = t('CRM.VIEWS.DUPLICATE');
  savedViewDialog.value.open({
    title,
    name: copying
      ? t('CRM.VIEWS.COPY_NAME', { name: view.name }).slice(0, 255)
      : view?.name,
    shared: editing && view.shared,
  });
};
const openDeleteSegmentDialog = () => {
  segmentToDelete.value = props.activeSegment;
  deleteSegmentDialogRef.value?.dialogRef.open();
};

const onCreate = async contact => {
  try {
    await store.dispatch('contacts/create', contact);
    createNewContactDialogRef.value?.onSuccess();
    useAlert(
      t('CONTACTS_LAYOUT.HEADER.ACTIONS.CONTACT_CREATION.SUCCESS_MESSAGE')
    );
  } catch (error) {
    const i18nPrefix = 'CONTACTS_LAYOUT.HEADER.ACTIONS.CONTACT_CREATION';
    if (error instanceof DuplicateContactException) {
      if (error.data.includes('email')) {
        useAlert(t(`${i18nPrefix}.EMAIL_ADDRESS_DUPLICATE`));
      } else if (error.data.includes('phone_number')) {
        useAlert(t(`${i18nPrefix}.PHONE_NUMBER_DUPLICATE`));
      }
    } else if (error instanceof ExceptionWithMessage) {
      useAlert(error.data);
    } else {
      useAlert(t(`${i18nPrefix}.ERROR_MESSAGE`));
    }
  }
};

const closeAdvanceFiltersModal = () => {
  showFiltersModal.value = false;
  appliedFilter.value = [];
};

const onViewWriteError = async error => {
  if (error?.cause?.response?.status === 409) {
    closeAdvanceFiltersModal();
    savedViewDialog.value?.close();
    deleteSegmentDialogRef.value?.dialogRef.close();
    await store.dispatch('customViews/get', 'contact');
    useAlert(t('CRM.VIEWS.STALE'));
  } else {
    useAlert(t('CRM.VIEWS.ERROR'));
  }
};

const saveSegment = async ({ name, shared }) => {
  if (viewsUiFlags.value.isCreating) return;
  const { mode, view } = viewDraft.value;
  const editing = mode === 'edit';
  try {
    const query =
      view?.query || filterQueryGenerator(useSnakeCase(appliedFilters.value));
    const payload = {
      name,
      shared,
      filter_type: 'contact',
      query: {
        ...query,
        sort:
          mode === 'copy' ? query.sort || currentSort.value : currentSort.value,
        ...(mode !== 'copy' && props.columnKeys.length
          ? { columns: props.columnKeys }
          : {}),
      },
    };
    const response = await (editing
      ? store.dispatch('customViews/update', { ...view, ...payload })
      : store.dispatch('customViews/create', payload));
    if (!response) return;
    savedViewDialog.value.close();
    useAlert(t('CRM.VIEWS.SAVED', { name }));
    const segmentId = response?.data?.id;
    if (editing || !segmentId) return;
    router.push({
      name: 'contacts_dashboard_segments_index',
      params: { segmentId },
      query: { page: 1 },
    });
  } catch (error) {
    await onViewWriteError(error);
  }
};

const onDeleteSegment = async payload => {
  try {
    await store.dispatch('customViews/delete', {
      id: segmentToDelete.value.id,
      lockVersion: segmentToDelete.value.lock_version,
      ...payload,
    });
    router.push({
      name: 'contacts_dashboard_index',
      query: {
        page: 1,
      },
    });
    deleteSegmentDialogRef.value?.dialogRef.close();
    useAlert(
      t('CONTACTS_LAYOUT.HEADER.ACTIONS.FILTERS.DELETE_SEGMENT.SUCCESS_MESSAGE')
    );
  } catch (error) {
    await onViewWriteError(error);
  }
};

const clearFilters = async () => {
  emit('clearFilters');
};

const onApplyFilter = async payload => {
  payload = useSnakeCase(payload);
  emit('applyFilter', filterQueryGenerator(payload));
  showFiltersModal.value = false;
};

const onUpdateSegment = async (payload, segmentName) => {
  if (viewsUiFlags.value.isCreating) return;
  const view = segmentToFilter.value;
  const payloadData = {
    ...view,
    name: segmentName,
    query: {
      ...view.query,
      ...filterQueryGenerator(useSnakeCase(payload)),
      sort: currentSort.value,
      ...(props.columnKeys.length ? { columns: props.columnKeys } : {}),
    },
  };
  try {
    await store.dispatch('customViews/update', payloadData);
    closeAdvanceFiltersModal();
    useAlert(t('CRM.VIEWS.SAVED', { name: segmentName }));
  } catch (error) {
    await onViewWriteError(error);
  }
};

const setParamsForEditSegmentModal = () => {
  return {
    countries,
    filterTypes: contactFilterItems,
    allCustomAttributes: useSnakeCase(contactAttributes.value),
    labels: labels.value || [],
  };
};

const initializeSegmentToFilterModal = segment => {
  const query = unref(segment)?.query?.payload;
  if (!Array.isArray(query)) return;

  const newFilters = query.map(filter => {
    const transformed = useCamelCase(filter);
    const values = Array.isArray(transformed.values)
      ? generateValuesForEditCustomViews(
          useSnakeCase(filter),
          setParamsForEditSegmentModal()
        )
      : [];

    return {
      attributeKey: transformed.attributeKey,
      timezone: transformed.timezone,
      attributeModel: transformed.attributeModel,
      customAttributeType: transformed.customAttributeType,
      filterOperator: transformed.filterOperator,
      queryOperator: transformed.queryOperator ?? 'and',
      values,
    };
  });

  appliedFilter.value = [...appliedFilter.value, ...newFilters];
};

const onToggleFilters = () => {
  if (hasActiveSegments.value && !canEditSegment.value) return;
  appliedFilter.value = [];
  if (hasActiveSegments.value) {
    segmentToFilter.value = props.activeSegment;
    initializeSegmentToFilterModal(props.activeSegment);
  } else {
    appliedFilter.value = props.hasAppliedFilters
      ? [...appliedFilters.value]
      : [
          {
            attributeKey: 'name',
            filterOperator: 'equal_to',
            values: '',
            queryOperator: 'and',
            attributeModel: 'standard',
          },
        ];
  }
  showFiltersModal.value = true;
};

defineExpose({
  onToggleFilters,
});

usePageCommands(() => [
  {
    id: 'new_contact',
    title: t('CONTACTS_LAYOUT.HEADER.ACTIONS.CONTACT_CREATION.ADD_CONTACT'),
    run: openCreateNewContactDialog,
  },
  ...(!props.searchValue &&
  !props.segmentsId &&
  !props.isLabelView &&
  !props.isActiveView
    ? [
        {
          id: 'save_contact_view',
          title: t('CRM.VIEWS.SAVE_CURRENT'),
          icon: 'i-lucide-bookmark-plus',
          run: () => openSavedViewDialog('create'),
        },
      ]
    : []),
  ...(checkPermissions(['administrator', 'contact_manage'])
    ? [
        {
          id: 'import_contacts',
          title: t(
            'CONTACTS_LAYOUT.HEADER.ACTIONS.CONTACT_CREATION.IMPORT_CONTACT'
          ),
          icon: 'i-lucide-upload',
          run: openContactImportDialog,
        },
      ]
    : []),
]);
</script>

<template>
  <ContactsHeader
    :show-search="showSearch"
    :search-value="searchValue"
    :active-sort="activeSort"
    :active-ordering="activeOrdering"
    :header-title="headerTitle"
    :is-segments-view="hasActiveSegments"
    :can-edit-segment="canEditSegment"
    :is-label-view="isLabelView"
    :is-active-view="isActiveView"
    :has-active-filters="hasAppliedFilters"
    :button-label="t('CONTACTS_LAYOUT.HEADER.MESSAGE_BUTTON')"
    @search="emit('search', $event)"
    @update:sort="emit('update:sort', $event)"
    @add="openCreateNewContactDialog"
    @import="openContactImportDialog"
    @export="openContactExportDialog"
    @filter="onToggleFilters"
    @create-segment="openSavedViewDialog('create')"
    @edit-segment="openSavedViewDialog('edit')"
    @duplicate-segment="openSavedViewDialog('copy')"
    @delete-segment="openDeleteSegmentDialog"
  >
    <template #filter>
      <div class="absolute mt-1 start-4 sm:start-6 top-full">
        <ContactsFilter
          v-if="showFiltersModal"
          v-model="appliedFilter"
          :segment-name="activeSegmentName"
          :is-segment-view="hasActiveSegments"
          @apply-filter="onApplyFilter"
          @update-segment="onUpdateSegment"
          @close="closeAdvanceFiltersModal"
          @clear-filters="clearFilters"
        />
      </div>
    </template>
  </ContactsHeader>

  <CreateNewContactDialog ref="createNewContactDialogRef" @create="onCreate" />
  <SavedViewDialog
    ref="savedViewDialog"
    :pending="viewsUiFlags.isCreating"
    @save="saveSegment"
  />
  <DeleteSegmentDialog ref="deleteSegmentDialogRef" @delete="onDeleteSegment" />
</template>
