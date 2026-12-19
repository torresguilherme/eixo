<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import SettingsLayout from '../SettingsLayout.vue';
import BaseSettingsHeader from '../components/BaseSettingsHeader.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import StepCard from './components/StepCard.vue';

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const { accountScopedRoute } = useAccount();
const store = useAiAgentsStore();
const loading = ref(true);

const selected = computed(() => {
  const inboxId = Number(route.query.inboxId);
  return (
    store.getAgents.find(agent =>
      agent.channels?.some(channel => channel.inboxId === inboxId)
    ) || store.getAgents[0]
  );
});

const openCentral = () =>
  router.push(
    accountScopedRoute(
      'settings_ai_agent_central',
      {},
      { agentId: selected.value?.id }
    )
  );

onMounted(async () => {
  try {
    await store.fetch();
  } catch (error) {
    useAlert(error.message);
  } finally {
    loading.value = false;
  }
});
</script>

<template>
  <SettingsLayout :is-loading="loading" :no-records-found="false">
    <template #header>
      <BaseSettingsHeader
        :title="t('AI_AGENT.HEADER')"
        :description="t('AI_AGENT.CENTRAL.LEGACY_HELP')"
      />
    </template>
    <template #body>
      <div class="flex flex-col gap-4 pb-8">
        <Button
          class="self-start"
          :label="t('AI_AGENT.CENTRAL.TITLE')"
          @click="openCentral"
        />
        <template v-if="selected">
          <StepCard :number="1" :title="t('AI_AGENT.INBOX.TITLE')">
            <ul class="m-0 list-none">
              <li v-for="channel in selected.channels" :key="channel.id">
                {{ channel.inboxName }}
              </li>
            </ul>
          </StepCard>
          <StepCard :number="2" :title="t('AI_AGENT.COMPANY.TITLE')">
            <p class="m-0 whitespace-pre-wrap break-words">
              {{ selected.businessDescription }}
            </p>
          </StepCard>
          <StepCard :number="3" :title="t('AI_AGENT.CENTRAL.TABS.BEHAVIOR')">
            <p class="m-0 font-medium">{{ selected.name }}</p>
            <p class="m-0 whitespace-pre-wrap break-words">
              {{ selected.instructions }}
            </p>
          </StepCard>
        </template>
        <p v-else class="m-0 text-sm text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.NO_AGENT.TITLE') }}
        </p>
      </div>
    </template>
  </SettingsLayout>
</template>
