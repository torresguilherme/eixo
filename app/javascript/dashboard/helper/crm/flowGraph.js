import { buildEndStep, nextStepKey } from './automationFlowPayload';

// Editing operations of the Salesbot canvas. The runtime walks a flow as an ordered list:
// each step falls through to the next, an `end` stops, a `goto` jumps to a named step, and
// an `if` runs one of its two inner branches before continuing. Every operation here keeps
// the canvas honest to that model: a connection is the order of the list, never a free
// wire the runtime would not follow. Node coordinates are only the drawing.

export const PAUSING_KINDS = ['wait', 'ask'];
const TERMINAL_KINDS = ['end', 'goto'];

const indexOfKey = (steps, key) =>
  steps.findIndex(step => step.stepKey === key);

// Makes `toKey` run right after `fromKey` by moving it in the list. Returns the same list
// when it already follows, or when either step is missing.
export const connectSteps = (steps, fromKey, toKey) => {
  const fromIndex = indexOfKey(steps, fromKey);
  const toIndex = indexOfKey(steps, toKey);
  if (fromIndex === -1 || toIndex === -1 || fromIndex === toIndex) return steps;
  if (toIndex === fromIndex + 1) return steps;

  const list = [...steps];
  const [moved] = list.splice(toIndex, 1);
  const insertAt = list.findIndex(step => step.stepKey === fromKey) + 1;
  list.splice(insertAt, 0, moved);
  return list;
};

// Whether a step continues to the next one in the list. An end stops and a goto jumps, so
// neither has a "next" link to remove.
export const fallsThrough = step => !TERMINAL_KINDS.includes(step.kind);

// Removes the link from `fromKey` to the step after it by inserting an end step between
// them, the only way the runtime can stop a step from continuing. The end is placed just
// below the source in the drawing.
export const disconnectAfter = (steps, fromKey) => {
  const fromIndex = indexOfKey(steps, fromKey);
  if (fromIndex === -1 || fromIndex === steps.length - 1) return steps;
  const source = steps[fromIndex];
  if (!fallsThrough(source)) return steps;

  const end = {
    ...buildEndStep(),
    positionX: source.positionX ?? null,
    positionY: Number.isFinite(source.positionY)
      ? source.positionY + 140
      : null,
  };
  return [...steps.slice(0, fromIndex + 1), end, ...steps.slice(fromIndex + 1)];
};

// A copy of a step placed right after it. The copy gets a new key and no name, because
// step names are unique jump targets; branch steps inside an if are copied as they are.
export const duplicateStep = (steps, key) => {
  const index = indexOfKey(steps, key);
  if (index === -1) return { steps, key: null };
  const source = steps[index];
  const copy = {
    ...source,
    stepKey: nextStepKey(),
    label: '',
    positionX: Number.isFinite(source.positionX) ? source.positionX + 40 : null,
    positionY: Number.isFinite(source.positionY) ? source.positionY + 40 : null,
    payload: JSON.parse(JSON.stringify(source.payload || {})),
  };
  if (copy.payload.label && source.kind !== 'goto') copy.payload.label = '';
  return {
    steps: [...steps.slice(0, index + 1), copy, ...steps.slice(index + 1)],
    key: copy.stepKey,
  };
};

// The name a goto points at, and the index of the named step.
const gotoTargetIndex = (steps, step) =>
  steps.findIndex(
    candidate => candidate.label && candidate.label === step.payload?.label
  );

// Indexes the runtime can reach from the first step, following fall-through, jumps and
// the continuation after an if.
const reachableIndexes = steps => {
  const reached = new Set();
  const queue = steps.length ? [0] : [];
  while (queue.length) {
    const index = queue.shift();
    if (index >= 0 && index < steps.length && !reached.has(index)) {
      reached.add(index);
      const step = steps[index];
      if (step.kind === 'goto') queue.push(gotoTargetIndex(steps, step));
      else if (step.kind !== 'end') queue.push(index + 1);
    }
  }
  return reached;
};

// The stage filter of a flow started by a stage change: a single `pipeline_stage_id`
// condition, the same shape the deal rules use. Returns the stage id, or null.
export const stageFilterOf = conditions => {
  const condition = (conditions || []).find(
    item => item.attribute_key === 'pipeline_stage_id'
  );
  return condition ? (Array(condition.values).flat()[0] ?? null) : null;
};

// Replaces the stage filter in `conditions` (or removes it with a null id), keeping any
// other condition as it is.
export const stageConditions = (stageId, conditions = []) => {
  const others = (conditions || []).filter(
    item => item.attribute_key !== 'pipeline_stage_id'
  );
  if (stageId === null || stageId === undefined || stageId === '')
    return others;
  return [
    {
      attribute_key: 'pipeline_stage_id',
      filter_operator: 'equal_to',
      values: [Number(stageId)],
      query_operator: 'and',
    },
    ...others,
  ];
};

const isEmptyText = value => !String(value || '').trim();

// Whether walking this step can end the runtime's pass: a wait or a question always does,
// an if does when one of its branches holds a wait. The runtime still stops a loop whose
// branch skipped the wait, so this only avoids flagging loops that can legitimately pause.
const mayPause = step =>
  PAUSING_KINDS.includes(step.kind) ||
  (step.kind === 'if' &&
    ['then', 'else'].some(branch =>
      (step.payload?.[branch] || []).some(inner => inner.kind === 'wait')
    ));

// Problems a flow has before it is saved. `error` blocks saving, because the runtime would
// stop or misbehave; `warning` is shown but allowed.
export const flowIssues = (steps, { eventName, conditions = [] } = {}) => {
  const issues = [];
  const add = (level, code, step = null) =>
    issues.push({ level, code, stepKey: step?.stepKey || null });

  if (!steps.length) {
    add('error', 'NO_STEPS');
    return issues;
  }

  steps.forEach((step, index) => {
    if (
      ['message', 'ask'].includes(step.kind) &&
      isEmptyText(step.payload?.content)
    ) {
      add('error', 'EMPTY_MESSAGE', step);
    }
    if (step.kind === 'action' && !step.payload?.action_name) {
      add('error', 'EMPTY_ACTION', step);
    }
    if (step.kind === 'if' && !(step.payload?.conditions || []).length) {
      add('error', 'EMPTY_CONDITION', step);
    }
    if (step.kind === 'goto') {
      const target = gotoTargetIndex(steps, step);
      if (target === -1) {
        add('error', 'BROKEN_JUMP', step);
      } else if (target <= index) {
        const loop = steps.slice(target, index);
        if (!loop.some(mayPause)) {
          add('error', 'LOOP_WITHOUT_PAUSE', step);
        }
      }
    }
  });

  if (eventName === 'deal_stage_changed' && !stageFilterOf(conditions)) {
    add('warning', 'ANY_STAGE_CHANGE');
  }

  const reached = reachableIndexes(steps);
  steps.forEach((step, index) => {
    if (!reached.has(index)) add('warning', 'UNREACHABLE', step);
  });

  return issues;
};

// The scale and pan that fit every node into the viewport, with a margin, never zooming in
// past 100% so a short flow is not blown up.
export const fitTransform = (
  bounds,
  viewport,
  { margin = 48, minScale = 0.4, maxScale = 1 } = {}
) => {
  if (!bounds || !viewport.width || !viewport.height) {
    return { scale: 1, pan: { x: 0, y: 0 } };
  }
  const width = bounds.maxX - bounds.minX;
  const height = bounds.maxY - bounds.minY;
  const scale = Math.min(
    maxScale,
    Math.max(
      minScale,
      Math.min(
        (viewport.width - margin * 2) / Math.max(width, 1),
        (viewport.height - margin * 2) / Math.max(height, 1)
      )
    )
  );
  return {
    scale: Math.round(scale * 100) / 100,
    pan: {
      x: Math.round((viewport.width - width * scale) / 2 - bounds.minX * scale),
      y: Math.round(margin - bounds.minY * scale),
    },
  };
};
