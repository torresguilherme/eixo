<script setup>
import { toMoneyParam } from 'dashboard/helper/money';
import { DEFAULT_DEAL_CURRENCY } from 'dashboard/helper/crm/constants';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useCrmGoalsStore } from 'dashboard/stores/crm/goals';
import { useCrmRelationOptions } from 'dashboard/composables/crm/useCrmRelationOptions';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';

const TEAM = 'team';

const { t } = useI18n();
const store = useCrmGoalsStore();
const { loadOptions } = useCrmRelationOptions();

const pad = value => String(value).padStart(2, '0');
const today = new Date();
const month = ref(`${today.getFullYear()}-${pad(today.getMonth() + 1)}`);
const agents = ref([]);
const drafts = reactive({});
const newGoal = reactive({ who: TEAM, targetValue: '', targetWonCount: '' });

const goals = computed(() => store.getGoals);
const isSaving = computed(() => store.getUIFlags.savingItem);

const whoLabel = goal =>
  goal.userId ? goal.user?.name || '' : t('CRM.SETTINGS.GOALS.TEAM');

// Only people (or the team) without a goal this month can get a new one.
const whoOptions = computed(() => {
  const taken = new Set(goals.value.map(goal => goal.userId || TEAM));
  return [
    { value: TEAM, label: t('CRM.SETTINGS.GOALS.TEAM') },
    ...agents.value,
  ].filter(option => !taken.has(option.value));
});

const draftOf = goal => {
  if (!drafts[goal.id]) {
    drafts[goal.id] = {
      targetValue: goal.targetValue,
      targetWonCount: goal.targetWonCount,
    };
  }
  return drafts[goal.id];
};

const load = async () => {
  try {
    await store.get(month.value);
    Object.keys(drafts).forEach(key => delete drafts[key]);
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.GOALS.SAVE_ERROR'));
  }
};

const save = async payload => {
  try {
    await store.save(payload);
    useAlert(t('CRM.SETTINGS.GOALS.SAVED'));
    return true;
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.GOALS.SAVE_ERROR'));
    return false;
  }
};

const updateGoal = goal => {
  const draft = draftOf(goal);
  if (
    Number(draft.targetValue) === Number(goal.targetValue) &&
    Number(draft.targetWonCount) === Number(goal.targetWonCount)
  ) {
    return;
  }
  save({
    id: goal.id,
    targetValue: toMoneyParam(draft.targetValue),
    targetWonCount: Number(draft.targetWonCount) || 0,
  });
};

const addGoal = async () => {
  const saved = await save({
    userId: newGoal.who === TEAM ? null : newGoal.who,
    periodStart: `${month.value}-01`,
    targetValue: toMoneyParam(newGoal.targetValue),
    targetWonCount: Number(newGoal.targetWonCount) || 0,
  });
  if (!saved) return;
  newGoal.targetValue = '';
  newGoal.targetWonCount = '';
  newGoal.who = whoOptions.value[0]?.value || TEAM;
};

const deleteGoal = async goal => {
  try {
    await store.delete(goal.id);
    useAlert(t('CRM.SETTINGS.GOALS.DELETED'));
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.GOALS.SAVE_ERROR'));
  }
};

watch(month, load);
onMounted(async () => {
  agents.value = await loadOptions('assignee');
  await load();
});
</script>

<template>
  <section class="flex flex-col gap-3">
    <div class="flex flex-wrap items-end justify-between gap-3">
      <div class="flex flex-col gap-1">
        <h2 class="mb-0 text-base font-medium text-n-slate-12">
          {{ t('CRM.SETTINGS.GOALS.TITLE') }}
        </h2>
        <p class="mb-0 text-sm text-n-slate-11">
          {{ t('CRM.SETTINGS.GOALS.SUBTITLE') }}
        </p>
      </div>
      <Input
        v-model="month"
        type="month"
        :aria-label="t('CRM.SETTINGS.GOALS.MONTH')"
      />
    </div>

    <p v-if="!goals.length" class="mb-0 text-sm text-n-slate-11">
      {{ t('CRM.SETTINGS.GOALS.EMPTY') }}
    </p>
    <ul v-else class="flex flex-col gap-2 m-0 list-none">
      <li
        v-for="goal in goals"
        :key="goal.id"
        class="grid items-center grid-cols-[1fr_10rem_8rem_auto] gap-2"
        data-test="crm-goal"
      >
        <span class="text-sm truncate text-n-slate-12">
          {{ whoLabel(goal) }}
        </span>
        <MoneyInput
          v-model="draftOf(goal).targetValue"
          :currency="DEFAULT_DEAL_CURRENCY"
          :aria-label="t('CRM.SETTINGS.GOALS.TARGET_VALUE')"
          @blur="updateGoal(goal)"
          @enter="updateGoal(goal)"
        />
        <Input
          v-model="draftOf(goal).targetWonCount"
          type="number"
          min="0"
          :aria-label="t('CRM.SETTINGS.GOALS.TARGET_WON_COUNT')"
          @blur="updateGoal(goal)"
          @enter="updateGoal(goal)"
        />
        <ConfirmButton
          variant="ghost"
          color="slate"
          confirm-color="ruby"
          size="xs"
          icon="i-lucide-trash-2"
          :aria-label="t('CRM.SETTINGS.GOALS.DELETE')"
          @click="deleteGoal(goal)"
        />
      </li>
    </ul>

    <form
      v-if="whoOptions.length"
      class="grid items-end grid-cols-1 gap-2 sm:grid-cols-[1fr_10rem_8rem_auto]"
      @submit.prevent="addGoal"
    >
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.SETTINGS.GOALS.WHO') }}
        </span>
        <Select
          v-model="newGoal.who"
          :options="whoOptions"
          :aria-label="t('CRM.SETTINGS.GOALS.WHO')"
          class="w-full"
        />
      </label>
      <MoneyInput
        v-model="newGoal.targetValue"
        :currency="DEFAULT_DEAL_CURRENCY"
        :label="t('CRM.SETTINGS.GOALS.TARGET_VALUE')"
      />
      <Input
        v-model="newGoal.targetWonCount"
        type="number"
        min="0"
        :label="t('CRM.SETTINGS.GOALS.TARGET_WON_COUNT')"
      />
      <Button
        type="submit"
        size="sm"
        icon="i-lucide-plus"
        :label="t('CRM.SETTINGS.GOALS.ADD')"
        :is-loading="isSaving"
        :disabled="
          !Number(newGoal.targetValue) && !Number(newGoal.targetWonCount)
        "
      />
    </form>
  </section>
</template>
