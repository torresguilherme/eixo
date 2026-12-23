import { toMoneyParam } from 'dashboard/helper/money';

const toNullableNumber = value => {
  if (value === '' || value === null || value === undefined) return null;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? null : parsed;
};

const baseDealFields = form => ({
  name: form.name,
  // Exact decimal string; a float could round 1500.50 on the way.
  value: toMoneyParam(form.value),
  currency: form.currency || null,
  probability: toNullableNumber(form.probability),
  expected_close_date: form.expectedCloseDate || null,
  source: form.source || null,
});

const optionalRelations = form => {
  const relations = {};
  if ('contactId' in form) relations.contact_id = form.contactId || null;
  if ('companyId' in form) relations.company_id = form.companyId || null;
  if ('assigneeId' in form) relations.assignee_id = form.assigneeId || null;
  return relations;
};

// Create requires the pipeline and stage; status/probability are derived from
// the stage on the backend.
export const buildDealCreateParams = form => ({
  deal: {
    ...baseDealFields(form),
    pipeline_id: form.pipelineId,
    pipeline_stage_id: form.pipelineStageId,
    ...optionalRelations(form),
  },
});

// Update intentionally omits pipeline/stage/status: those only change through
// the move/close/reopen endpoints.
export const buildDealUpdateParams = form => ({
  deal: {
    ...('name' in form ? baseDealFields(form) : {}),
    ...optionalRelations(form),
    ...('customAttributes' in form
      ? { custom_attributes: form.customAttributes }
      : {}),
  },
});

export const buildPipelineParams = form => ({
  pipeline: {
    name: form.name,
    description: form.description || null,
    is_default: Boolean(form.isDefault),
    ...(form.position !== undefined
      ? { position: toNullableNumber(form.position) ?? 0 }
      : {}),
    ...(form.stages?.length
      ? {
          stages: form.stages.map(stage => ({
            name: stage.name,
            stage_type: stage.stageType || 'open',
            probability: toNullableNumber(stage.probability),
            color: stage.color || null,
          })),
        }
      : {}),
  },
});

export const buildPipelineStageParams = form => ({
  pipeline_stage: {
    name: form.name,
    stage_type: form.stageType,
    probability: toNullableNumber(form.probability),
    color: form.color || null,
    ...(form.position !== undefined
      ? { position: toNullableNumber(form.position) ?? 0 }
      : {}),
  },
});

export const buildMoveParams = ({ pipelineStageId, note, lostReasonId }) => ({
  pipeline_stage_id: pipelineStageId,
  ...(note ? { note } : {}),
  ...(lostReasonId ? { lost_reason_id: lostReasonId } : {}),
});

export const buildCloseParams = ({ status, note, lostReasonId }) => ({
  status,
  ...(note ? { note } : {}),
  ...(lostReasonId ? { lost_reason_id: lostReasonId } : {}),
});

export const buildReopenParams = ({ pipelineStageId, note }) => ({
  ...(pipelineStageId ? { pipeline_stage_id: pipelineStageId } : {}),
  ...(note ? { note } : {}),
});
