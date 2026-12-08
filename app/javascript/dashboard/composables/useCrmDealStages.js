import { ref } from 'vue';
import { useAccount } from 'dashboard/composables/useAccount';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import CrmPipelinesAPI from 'dashboard/api/crm/pipelines';

/**
 * Loads CRM pipeline stages for the automation form so a deal action can pick a
 * stage. Nothing is fetched when the CRM pipeline feature is off, and the stage
 * list stays empty until then, so the picker is simply empty.
 * @returns {Object} An object with a `stages` ref and a `load` function.
 */
export function useCrmDealStages() {
  const stages = ref([]);
  const { isCloudFeatureEnabled } = useAccount();

  const load = async () => {
    if (!isCloudFeatureEnabled(FEATURE_FLAGS.CRM_PIPELINE)) {
      stages.value = [];
      return;
    }
    try {
      const { data } = await CrmPipelinesAPI.get();
      stages.value = (data.payload || []).flatMap(pipeline =>
        (pipeline.pipeline_stages || []).map(stage => ({
          id: stage.id,
          name: `${pipeline.name} · ${stage.name}`,
        }))
      );
    } catch {
      stages.value = [];
    }
  };

  return { stages, load };
}
