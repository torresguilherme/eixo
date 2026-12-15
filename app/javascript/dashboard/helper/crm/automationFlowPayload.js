// Flow payloads mirror the API: a flow is a trigger event, optional conditions and an
// ordered list of steps. Each action step carries the same { action_name, action_params }
// shape the action inputs produce, so the backend can hand it to the action services. An if
// step carries deal conditions and two branches of actions/waits.

// Stable client-side key so the drag list can track rows without server ids.
let stepKeyCounter = 0;
export const nextStepKey = () => {
  stepKeyCounter += 1;
  return `step-${stepKeyCounter}`;
};

const normalizeCondition = condition => ({
  attribute_key: condition?.attribute_key || 'value',
  filter_operator: condition?.filter_operator || 'equal_to',
  values: condition?.values ?? '',
  query_operator: condition?.query_operator || 'and',
});

// A message/ask step's content and, for an ask, where the captured answer goes. An ask may
// also carry a validation the answer must pass before the flow continues.
const normalizeValidation = validation =>
  validation
    ? {
        type: validation.type || 'none',
        pattern: validation.pattern || '',
        min: validation.min ?? '',
        max: validation.max ?? '',
        message: validation.message || '',
      }
    : undefined;

const normalizeMessagePayload = payload => ({
  content: payload?.content || '',
  content_type: payload?.content_type || 'text',
  items: (payload?.items || []).map(item => ({
    title: item?.title || '',
    value: item?.value || '',
    uri: item?.uri || '',
  })),
  target: payload?.target
    ? {
        scope: payload.target.scope || 'variable',
        key: payload.target.key || '',
        name: payload.target.name || '',
      }
    : undefined,
  validation: normalizeValidation(payload?.validation),
});

// A step's own name, used as a `goto` target. A goto/end step has no name (a goto's
// `label` is its destination), so it never appears as a jump target.
const normalizeLabel = (kind, payload) =>
  kind === 'goto' || kind === 'end' ? '' : payload?.label || '';

// A step's canvas coordinates, or null when the step has never been placed. Null tells the
// canvas to lay the node out automatically.
const normalizePosition = step => ({
  positionX: Number.isFinite(step?.position_x) ? step.position_x : null,
  positionY: Number.isFinite(step?.position_y) ? step.position_y : null,
});

// Normalises a step coming back from the API into the shape the editor edits.
export const normalizeStep = step => {
  if (step?.kind === 'wait') {
    return {
      stepKey: nextStepKey(),
      kind: 'wait',
      label: normalizeLabel('wait', step.payload),
      ...normalizePosition(step),
      payload: { minutes: Number(step.payload?.minutes) || 0 },
    };
  }

  if (step?.kind === 'message' || step?.kind === 'ask') {
    return {
      stepKey: nextStepKey(),
      kind: step.kind,
      label: normalizeLabel(step.kind, step.payload),
      ...normalizePosition(step),
      payload: normalizeMessagePayload(step.payload),
    };
  }

  if (step?.kind === 'goto') {
    return {
      stepKey: nextStepKey(),
      kind: 'goto',
      label: '',
      ...normalizePosition(step),
      payload: { label: step.payload?.label || '' },
    };
  }

  if (step?.kind === 'end') {
    return {
      stepKey: nextStepKey(),
      kind: 'end',
      label: '',
      ...normalizePosition(step),
      payload: {},
    };
  }

  if (step?.kind === 'survey') {
    return {
      stepKey: nextStepKey(),
      kind: 'survey',
      label: normalizeLabel('survey', step.payload),
      ...normalizePosition(step),
      payload: {},
    };
  }

  if (step?.kind === 'if') {
    return {
      stepKey: nextStepKey(),
      kind: 'if',
      label: normalizeLabel('if', step.payload),
      ...normalizePosition(step),
      payload: {
        condition_source: step.payload?.condition_source || 'deal',
        conditions: (step.payload?.conditions || []).map(normalizeCondition),
        then: (step.payload?.then || []).map(normalizeStep),
        else: (step.payload?.else || []).map(normalizeStep),
      },
    };
  }

  return {
    stepKey: nextStepKey(),
    kind: 'action',
    label: normalizeLabel('action', step?.payload),
    ...normalizePosition(step),
    payload: {
      action_name: step?.payload?.action_name || '',
      action_params: step?.payload?.action_params || [],
    },
  };
};

// A fresh message step: a plain-text bot message the contact reads.
export const buildMessageStep = () => ({
  stepKey: nextStepKey(),
  kind: 'message',
  label: '',
  positionX: null,
  positionY: null,
  payload: { content: '', content_type: 'text', items: [] },
});

// A fresh ask step: a question that parks the run and captures the answer into a variable.
export const buildAskStep = () => ({
  stepKey: nextStepKey(),
  kind: 'ask',
  label: '',
  positionX: null,
  positionY: null,
  payload: {
    content: '',
    content_type: 'text',
    items: [],
    target: { scope: 'variable', key: '', name: '' },
    validation: { type: 'none', pattern: '', min: '', max: '', message: '' },
  },
});

// A fresh action/wait step for the builder, with a stable key.
export const buildActionStep = () => ({
  stepKey: nextStepKey(),
  kind: 'action',
  label: '',
  positionX: null,
  positionY: null,
  payload: { action_name: '', action_params: [] },
});

export const buildWaitStep = (minutes = 60) => ({
  stepKey: nextStepKey(),
  kind: 'wait',
  label: '',
  positionX: null,
  positionY: null,
  payload: { minutes },
});

// A fresh if step: one empty condition and two empty branches.
export const buildIfStep = () => ({
  stepKey: nextStepKey(),
  kind: 'if',
  label: '',
  positionX: null,
  positionY: null,
  payload: {
    condition_source: 'deal',
    conditions: [
      {
        attribute_key: 'value',
        filter_operator: 'equal_to',
        values: '',
        query_operator: 'and',
      },
    ],
    then: [],
    else: [],
  },
});

// A fresh goto step: jumps to the top-level step named by its label.
export const buildGotoStep = (label = '') => ({
  stepKey: nextStepKey(),
  kind: 'goto',
  label: '',
  positionX: null,
  positionY: null,
  payload: { label },
});

// A fresh end step: finishes the run early.
export const buildEndStep = () => ({
  stepKey: nextStepKey(),
  kind: 'end',
  label: '',
  positionX: null,
  positionY: null,
  payload: {},
});

// A fresh survey step: sends the inbox CSAT survey (the same one a resolved conversation
// gets) from the flow, then continues. The message comes from the inbox survey config.
export const buildSurveyStep = () => ({
  stepKey: nextStepKey(),
  kind: 'survey',
  label: '',
  positionX: null,
  positionY: null,
  payload: {},
});

// The step kinds the builder offers, shared by the list editor and the canvas palette so the
// vocabulary lives in one place. A branch editor passes a smaller set of its own.
export const defaultAddStepOptions = [
  {
    key: 'message',
    icon: 'i-lucide-message-square',
    color: 'blue',
    build: buildMessageStep,
  },
  {
    key: 'ask',
    icon: 'i-lucide-message-circle-question',
    color: 'blue',
    build: buildAskStep,
  },
  {
    key: 'survey',
    icon: 'i-lucide-star',
    color: 'blue',
    build: buildSurveyStep,
  },
  {
    key: 'action',
    icon: 'i-lucide-plus',
    color: 'blue',
    build: buildActionStep,
  },
  {
    key: 'wait',
    icon: 'i-lucide-timer',
    color: 'slate',
    build: buildWaitStep,
  },
  {
    key: 'if',
    icon: 'i-lucide-git-branch',
    color: 'slate',
    build: buildIfStep,
  },
  {
    key: 'goto',
    icon: 'i-lucide-corner-down-right',
    color: 'slate',
    build: buildGotoStep,
  },
  {
    key: 'end',
    icon: 'i-lucide-circle-stop',
    color: 'slate',
    build: buildEndStep,
  },
];

// The activation window the flow only fires inside. Stored disabled by default so adding
// the field never starts gating existing flows.
export const normalizeActiveHours = activeHours => ({
  enabled: activeHours?.enabled === true,
  days: Array.isArray(activeHours?.days) ? activeHours.days.map(Number) : [],
  start: activeHours?.start || '09:00',
  end: activeHours?.end || '18:00',
});

// Only send the window when it is enabled; a disabled or untouched window stays out of the
// payload, so the flow keeps its "always active" default.
const activeHoursPayload = activeHours => {
  if (!activeHours?.enabled) return null;
  return {
    enabled: true,
    days: (activeHours.days || []).map(Number),
    start: activeHours.start,
    end: activeHours.end,
  };
};

export const normalizeFlow = flow => ({
  id: flow.id,
  name: flow.name || '',
  description: flow.description || '',
  eventName: flow.event_name,
  conditions: flow.conditions || [],
  active: flow.active !== false,
  stopOnAgentReply: flow.stop_on_agent_reply !== false,
  activeHours: normalizeActiveHours(flow.active_hours),
  inboxIds: Array.isArray(flow.inbox_ids) ? flow.inbox_ids.map(Number) : [],
  steps: (flow.steps || []).map(normalizeStep),
});

const flowFields = flow => ({
  name: flow.name,
  description: flow.description || null,
  event_name: flow.eventName,
  conditions: flow.conditions || [],
  active: flow.active !== false,
  stop_on_agent_reply: flow.stopOnAgentReply !== false,
  active_hours: activeHoursPayload(flow.activeHours),
  inbox_ids: (flow.inboxIds || []).map(Number),
});

// A branch step is only ever an action or a wait; the backend rejects anything else inside a
// branch, so the payload is trimmed to those two shapes.
const branchStepPayload = step =>
  step.kind === 'wait'
    ? { kind: 'wait', payload: { minutes: Number(step.payload.minutes) || 0 } }
    : {
        kind: 'action',
        payload: {
          action_name: step.payload.action_name,
          action_params: step.payload.action_params,
        },
      };

const askTarget = target => {
  const scope = target?.scope || 'variable';
  return scope === 'variable'
    ? { scope, name: target?.name || target?.key || '' }
    : { scope, key: target?.key || '' };
};

// A message step's stored payload: the content, its type, and (only for an interactive
// prompt) its items. An ask adds where the captured answer is written.
const messageStepPayload = step => {
  const payload = {
    content: step.payload.content,
    content_type: step.payload.content_type || 'text',
  };
  if (payload.content_type === 'input_select') {
    payload.items = (step.payload.items || [])
      .filter(item => item.title)
      .map(item => ({
        title: item.title,
        value: item.value || item.title,
        ...(item.uri ? { uri: item.uri } : {}),
      }));
  }
  if (step.kind === 'ask') {
    payload.target = askTarget(step.payload.target);
    const validation = step.payload.validation;
    if (validation && validation.type && validation.type !== 'none') {
      payload.validation = {
        type: validation.type,
        ...(validation.type === 'regex' ? { pattern: validation.pattern } : {}),
        ...(validation.type === 'range'
          ? { min: validation.min, max: validation.max }
          : {}),
        ...(validation.message ? { message: validation.message } : {}),
      };
    }
  }
  return payload;
};

// Merges a top-level step's name into its payload so a `goto` can resolve it. `goto`/`end`
// steps keep their own payload shape and are never named.
const withLabel = (step, payload) =>
  step.label ? { ...payload, label: step.label } : payload;

// Adds the step's canvas coordinates as top-level attributes (they are columns, not part of
// the payload). A step never placed on the canvas sends none, so the server keeps its
// automatic layout.
const withPosition = (step, attributes) => {
  const placed = { ...attributes };
  if (Number.isFinite(step.positionX) && Number.isFinite(step.positionY)) {
    placed.position_x = step.positionX;
    placed.position_y = step.positionY;
  }
  return placed;
};

// Steps are always sent whole: the backend replaces the ordered list on each write. A
// top-level step's name is merged into its payload as `label` and its canvas coordinates
// ride along as columns; a goto keeps its destination in the payload, and a branch step
// never carries a name or a position.
const flowSteps = flow =>
  (flow.steps || []).map(step => {
    if (step.kind === 'wait') {
      return withPosition(step, {
        kind: 'wait',
        payload: withLabel(step, {
          minutes: Number(step.payload.minutes) || 0,
        }),
      });
    }
    if (step.kind === 'if') {
      return withPosition(step, {
        kind: 'if',
        payload: withLabel(step, {
          condition_source: step.payload.condition_source || 'deal',
          conditions: step.payload.conditions,
          then: (step.payload.then || []).map(branchStepPayload),
          else: (step.payload.else || []).map(branchStepPayload),
        }),
      });
    }
    if (step.kind === 'message' || step.kind === 'ask') {
      return withPosition(step, {
        kind: step.kind,
        payload: withLabel(step, messageStepPayload(step)),
      });
    }
    if (step.kind === 'goto') {
      return withPosition(step, {
        kind: 'goto',
        payload: { label: step.payload.label || '' },
      });
    }
    if (step.kind === 'end') {
      return withPosition(step, { kind: 'end', payload: {} });
    }
    if (step.kind === 'survey') {
      return withPosition(step, {
        kind: 'survey',
        payload: withLabel(step, {}),
      });
    }
    return withPosition(step, {
      kind: 'action',
      payload: withLabel(step, {
        action_name: step.payload.action_name,
        action_params: step.payload.action_params,
      }),
    });
  });

export const buildFlowCreateParams = flow => ({
  automation_flow: { ...flowFields(flow), steps: flowSteps(flow) },
});

export const buildFlowUpdateParams = flow => ({
  automation_flow: { ...flowFields(flow), steps: flowSteps(flow) },
});

// --- Canvas layout and edges ------------------------------------------------------------
//
// The canvas edits the same top-level step list the runtime walks. It only needs a position
// per node and the connections between them; both are derived from the list, so nothing new
// is stored. A step without a saved position is placed by a simple top-down layout.

// The vertical gap between nodes in the automatic layout, and the top/left margins so the
// flow opens centered in the canvas with breathing room rather than hugging a corner. The
// start Y leaves room for the trigger card the canvas draws above the first step.
export const AUTO_LAYOUT_Y_GAP = 160;
export const AUTO_LAYOUT_START_Y = 160;
export const AUTO_LAYOUT_CENTER_X = 556; // (canvas width 1400 - node width 288) / 2

// Fills in a position for every top-level step that has none, leaving saved positions
// untouched. The canvas calls this so every node has coordinates to render. Steps without a
// saved position are centered horizontally and stacked top-down with a margin, so a fresh
// flow reads as a centered column like the Salesbot it is.
export const layoutSteps = (
  steps,
  { centerX = AUTO_LAYOUT_CENTER_X, startY = AUTO_LAYOUT_START_Y } = {}
) =>
  steps.map((step, index) => ({
    ...step,
    positionX: step.positionX ?? centerX,
    positionY: step.positionY ?? startY + index * AUTO_LAYOUT_Y_GAP,
  }));

// The connections between top-level steps, as `{ from, to, kind }` where `from`/`to` are
// step keys. `kind` is `flow` for the normal fall-through to the next step, `jump` for a
// goto to a named step, and `end` for a terminal end step. A named step may be the target
// of more than one jump, and a goto with an unknown label has no target.
export const computeEdges = steps => {
  const edges = [];
  const keyByLabel = new Map();
  steps.forEach(step => {
    if (step.label) keyByLabel.set(step.label, step.stepKey);
  });

  steps.forEach((step, index) => {
    if (step.kind === 'end') return;
    if (step.kind === 'goto') {
      const to = keyByLabel.get(step.payload?.label);
      if (to) edges.push({ from: step.stepKey, to, kind: 'jump' });
      return;
    }
    const next = steps[index + 1];
    if (next)
      edges.push({ from: step.stepKey, to: next.stepKey, kind: 'flow' });
  });

  return edges;
};

// Reorders the top-level steps so their array order matches their vertical position on the
// canvas. The runtime walks the list in order, so the canvas's top-to-bottom reading order
// must become the stored order. Steps at the same y keep their previous relative order.
export const orderByPosition = steps =>
  [...steps].sort((a, b) => {
    const ay = a.positionY ?? 0;
    const by = b.positionY ?? 0;
    return ay - by;
  });
