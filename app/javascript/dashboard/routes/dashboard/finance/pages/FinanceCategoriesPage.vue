<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useFinanceCategoriesStore } from 'dashboard/stores/finance/categories';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import { kindColor, kindLabelKey } from 'dashboard/helper/finance/constants';
import FinancePageLayout from '../components/FinancePageLayout.vue';
import FinanceCategoryFormDialog from '../components/FinanceCategoryFormDialog.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const categoriesStore = useFinanceCategoriesStore();

const formRef = ref(null);

const categories = computed(() => categoriesStore.getCategories);
const uiFlags = computed(() => categoriesStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !categories.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const fetchCategories = async () => {
  try {
    await categoriesStore.get();
  } catch (error) {
    useAlert(error.message || t('FINANCE.COMMON.GENERIC_ERROR'));
  }
};

const handleCreate = () => formRef.value?.open();
const handleEdit = category => formRef.value?.open({ category });

const handleSubmit = async ({ payload, id }) => {
  try {
    if (id) {
      await categoriesStore.update(id, { finance_category: payload });
      useAlert(t('FINANCE.CATEGORIES.UPDATE_SUCCESS'));
    } else {
      await categoriesStore.create({ finance_category: payload });
      useAlert(t('FINANCE.CATEGORIES.CREATE_SUCCESS'));
    }
    formRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('FINANCE.CATEGORIES.SAVE_ERROR'));
  }
};

const handleDelete = async category => {
  try {
    await categoriesStore.delete(category.id);
    useAlert(t('FINANCE.CATEGORIES.DELETE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('FINANCE.CATEGORIES.DELETE_ERROR'));
  }
};

onMounted(fetchCategories);
</script>

<template>
  <FinancePageLayout
    :overline="t('FINANCE.NAV.TITLE')"
    :title="t('FINANCE.CATEGORIES.TITLE')"
    :subtitle="t('FINANCE.CATEGORIES.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        color="blue"
        icon="i-lucide-plus"
        :label="t('FINANCE.CATEGORIES.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!categories.length"
        :title="t('FINANCE.CATEGORIES.EMPTY')"
        :subtitle="t('FINANCE.CATEGORIES.EMPTY_SUBTITLE')"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            v-if="isAdmin"
            color="blue"
            :label="t('FINANCE.CATEGORIES.NEW')"
            @click="handleCreate"
          />
        </template>
      </EmptyStateLayout>

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('FINANCE.CATEGORIES.COLUMNS.NAME') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('FINANCE.CATEGORIES.COLUMNS.KIND') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('FINANCE.CATEGORIES.COLUMNS.STATUS') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('FINANCE.CATEGORIES.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="category in categories"
              :key="category.id"
              class="group hover:bg-n-alpha-1"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12">
                  {{ category.name }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <WootLabel
                  compact
                  :label="t(kindLabelKey(category.kind))"
                  :color="kindColor(category.kind)"
                />
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{
                    category.active
                      ? t('FINANCE.COMMON.ACTIVE')
                      : t('FINANCE.COMMON.INACTIVE')
                  }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div
                  class="flex items-center justify-end gap-1 opacity-0 group-hover:opacity-100 focus-within:opacity-100"
                >
                  <Button
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('FINANCE.COMMON.EDIT')"
                    @click="handleEdit(category)"
                  />
                  <ConfirmButton
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('FINANCE.COMMON.DELETE')"
                    @click="handleDelete(category)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <FinanceCategoryFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </FinancePageLayout>
</template>
