import {
  nextStepKey,
  normalizeStep,
  normalizeFlow,
  buildActionStep,
  buildAskStep,
  buildWaitStep,
  buildIfStep,
  buildMessageStep,
  buildGotoStep,
  buildEndStep,
  buildSurveyStep,
  buildFlowCreateParams,
  buildFlowUpdateParams,
  layoutSteps,
  computeEdges,
  orderByPosition,
  AUTO_LAYOUT_Y_GAP,
  AUTO_LAYOUT_START_Y,
  AUTO_LAYOUT_CENTER_X,
} from '../automationFlowPayload';

describe('crm automationFlowPayload', () => {
  it('generates unique step keys', () => {
    const first = nextStepKey();
    const second = nextStepKey();
    expect(first).not.toBe(second);
  });

  describe('normalizeStep', () => {
    it('normalises a wait step and coerces minutes to a number', () => {
      const step = normalizeStep({ kind: 'wait', payload: { minutes: '30' } });
      expect(step).toMatchObject({ kind: 'wait', payload: { minutes: 30 } });
      expect(step.stepKey).toBeTruthy();
    });

    it('normalises an action step with safe defaults', () => {
      expect(normalizeStep({ kind: 'action', payload: {} })).toMatchObject({
        kind: 'action',
        payload: { action_name: '', action_params: [] },
      });
    });

    it('treats unknown kinds as actions', () => {
      expect(normalizeStep({}).kind).toBe('action');
    });

    it('normalises an if step, its conditions and both branches', () => {
      const step = normalizeStep({
        kind: 'if',
        payload: {
          conditions: [
            {
              attribute_key: 'value',
              filter_operator: 'is_greater_than',
              values: ['1000'],
            },
          ],
          then: [{ kind: 'action', payload: { action_name: 'create_task' } }],
          else: [{ kind: 'wait', payload: { minutes: '15' } }],
        },
      });

      expect(step.kind).toBe('if');
      expect(step.payload.condition_source).toBe('deal');
      expect(step.payload.conditions[0]).toMatchObject({
        attribute_key: 'value',
        filter_operator: 'is_greater_than',
      });
      expect(step.payload.then[0]).toMatchObject({
        kind: 'action',
        payload: { action_name: 'create_task' },
      });
      expect(step.payload.else[0]).toMatchObject({
        kind: 'wait',
        payload: { minutes: 15 },
      });
      // Branch steps also get their own keys for the drag list.
      expect(step.payload.then[0].stepKey).toBeTruthy();
    });
  });

  describe('normalizeFlow', () => {
    it('maps API snake_case onto editor shape and defaults active', () => {
      const flow = normalizeFlow({
        id: 7,
        name: 'Welcome',
        event_name: 'deal_created',
        steps: [{ kind: 'action', payload: { action_name: 'add_label' } }],
      });

      expect(flow).toMatchObject({
        id: 7,
        name: 'Welcome',
        eventName: 'deal_created',
        active: true,
      });
      expect(flow.steps).toHaveLength(1);
      expect(flow.steps[0].stepKey).toBeTruthy();
    });

    it('keeps an explicit inactive flow inactive', () => {
      expect(normalizeFlow({ active: false }).active).toBe(false);
    });
  });

  describe('step builders', () => {
    it('builds an empty action step and a wait step in minutes', () => {
      expect(buildActionStep()).toMatchObject({
        kind: 'action',
        payload: { action_name: '', action_params: [] },
      });
      expect(buildWaitStep(45)).toMatchObject({
        kind: 'wait',
        payload: { minutes: 45 },
      });
    });

    it('builds an if step with one condition and two empty branches', () => {
      const step = buildIfStep();
      expect(step.kind).toBe('if');
      expect(step.payload.condition_source).toBe('deal');
      expect(step.payload.conditions).toHaveLength(1);
      expect(step.payload.then).toEqual([]);
      expect(step.payload.else).toEqual([]);
    });

    it('builds a text message step and an ask step with a variable target', () => {
      expect(buildMessageStep()).toMatchObject({
        kind: 'message',
        payload: { content: '', content_type: 'text', items: [] },
      });
      expect(buildAskStep()).toMatchObject({
        kind: 'ask',
        payload: { content_type: 'text', target: { scope: 'variable' } },
      });
    });
  });

  describe('message and ask steps', () => {
    it('normalises an interactive message and its items', () => {
      const step = normalizeStep({
        kind: 'message',
        payload: {
          content: 'Pick',
          content_type: 'input_select',
          items: [{ title: 'A', value: 'a' }],
        },
      });

      expect(step.kind).toBe('message');
      expect(step.payload.content).toBe('Pick');
      expect(step.payload.items).toEqual([{ title: 'A', value: 'a', uri: '' }]);
    });

    it('normalises an ask step and its target', () => {
      const step = normalizeStep({
        kind: 'ask',
        payload: {
          content: 'Name?',
          content_type: 'text',
          target: { scope: 'contact', key: 'nickname' },
        },
      });

      expect(step.kind).toBe('ask');
      expect(step.payload.target).toMatchObject({
        scope: 'contact',
        key: 'nickname',
      });
    });

    it('serialises a message step, keeping items only for interactive prompts', () => {
      const params = buildFlowCreateParams({
        name: 'Greeter',
        eventName: 'conversation_created',
        steps: [
          {
            kind: 'message',
            stepKey: 'k1',
            payload: {
              content: 'Hi',
              content_type: 'text',
              items: [{ title: 'ignored' }],
            },
          },
          {
            kind: 'message',
            stepKey: 'k2',
            payload: {
              content: 'Pick',
              content_type: 'input_select',
              items: [
                { title: 'A', value: 'a' },
                { title: 'B', value: '' },
              ],
            },
          },
        ],
      });

      const [textStep, selectStep] = params.automation_flow.steps;
      expect(textStep).toEqual({
        kind: 'message',
        payload: { content: 'Hi', content_type: 'text' },
      });
      expect(selectStep.payload.items).toEqual([
        { title: 'A', value: 'a' },
        { title: 'B', value: 'B' },
      ]);
    });

    it('serialises a link button with its uri, dropping a blank one', () => {
      const params = buildFlowCreateParams({
        name: 'Links',
        eventName: 'conversation_created',
        steps: [
          {
            kind: 'message',
            stepKey: 'k1',
            payload: {
              content: 'Pick',
              content_type: 'input_select',
              items: [
                { title: 'Link', value: 'link', uri: 'https://example.com' },
                { title: 'Plain', value: 'plain', uri: '' },
              ],
            },
          },
        ],
      });

      expect(params.automation_flow.steps[0].payload.items).toEqual([
        { title: 'Link', value: 'link', uri: 'https://example.com' },
        { title: 'Plain', value: 'plain' },
      ]);
    });

    it('serialises an ask step with its target only', () => {
      const params = buildFlowCreateParams({
        name: 'Qualifier',
        eventName: 'conversation_created',
        steps: [
          {
            kind: 'ask',
            stepKey: 'k1',
            payload: {
              content: 'Budget?',
              content_type: 'text',
              target: { scope: 'variable', name: 'budget', key: '' },
            },
          },
        ],
      });

      expect(params.automation_flow.steps[0]).toEqual({
        kind: 'ask',
        payload: {
          content: 'Budget?',
          content_type: 'text',
          target: { scope: 'variable', name: 'budget' },
        },
      });
    });
  });

  describe('buildFlowCreateParams', () => {
    it('serialises fields and steps to the API payload', () => {
      const params = buildFlowCreateParams({
        name: 'Nurture',
        description: '',
        eventName: 'deal_stage_changed',
        active: true,
        steps: [
          buildActionStep(),
          { kind: 'wait', payload: { minutes: '60' } },
        ],
      });

      expect(params.automation_flow).toMatchObject({
        name: 'Nurture',
        description: null,
        event_name: 'deal_stage_changed',
        active: true,
      });
      expect(params.automation_flow.steps).toEqual([
        { kind: 'action', payload: { action_name: '', action_params: [] } },
        { kind: 'wait', payload: { minutes: 60 } },
      ]);
    });

    it('serialises an if step with trimmed branch payloads', () => {
      const params = buildFlowCreateParams({
        name: 'Branchy',
        eventName: 'deal_created',
        steps: [
          {
            kind: 'if',
            stepKey: 'k1',
            payload: {
              conditions: [
                {
                  attribute_key: 'value',
                  filter_operator: 'is_greater_than',
                  values: ['1000'],
                  query_operator: 'and',
                },
              ],
              then: [
                {
                  kind: 'action',
                  stepKey: 'k2',
                  payload: {
                    action_name: 'create_task',
                    action_params: ['High'],
                  },
                },
              ],
              else: [
                { kind: 'wait', stepKey: 'k3', payload: { minutes: '30' } },
              ],
            },
          },
        ],
      });

      const [step] = params.automation_flow.steps;
      expect(step.kind).toBe('if');
      expect(step.payload.condition_source).toBe('deal');
      expect(step.payload.conditions[0].attribute_key).toBe('value');
      expect(step.payload.then).toEqual([
        {
          kind: 'action',
          payload: { action_name: 'create_task', action_params: ['High'] },
        },
      ]);
      expect(step.payload.else).toEqual([
        { kind: 'wait', payload: { minutes: 30 } },
      ]);
      // The client-only stepKey must not leak into the payload.
      expect(step.payload.then[0]).not.toHaveProperty('stepKey');
    });

    it('serialises an if step that branches on a captured value', () => {
      const params = buildFlowCreateParams({
        name: 'Branchy',
        eventName: 'conversation_created',
        steps: [
          {
            kind: 'if',
            stepKey: 'k1',
            payload: {
              condition_source: 'variable',
              conditions: [
                {
                  attribute_key: 'orcamento',
                  filter_operator: 'equal_to',
                  values: ['alto'],
                  query_operator: 'and',
                },
              ],
              then: [],
              else: [],
            },
          },
        ],
      });

      const [step] = params.automation_flow.steps;
      expect(step.payload.condition_source).toBe('variable');
      expect(step.payload.conditions[0].attribute_key).toBe('orcamento');
    });
  });

  describe('buildFlowUpdateParams', () => {
    it('matches the create shape', () => {
      const flow = { name: 'X', eventName: 'deal_created', steps: [] };
      expect(buildFlowUpdateParams(flow)).toEqual({
        automation_flow: {
          name: 'X',
          description: null,
          event_name: 'deal_created',
          conditions: [],
          active: true,
          active_hours: null,
          inbox_ids: [],
          stop_on_agent_reply: true,
          steps: [],
        },
      });
    });

    it('keeps the bot running after an agent reply when asked', () => {
      const flow = {
        name: 'X',
        eventName: 'deal_created',
        steps: [],
        stopOnAgentReply: false,
      };
      expect(
        buildFlowUpdateParams(flow).automation_flow.stop_on_agent_reply
      ).toBe(false);
    });

    it('stops on agent reply by default when the server sends nothing', () => {
      expect(normalizeFlow({ name: 'X' }).stopOnAgentReply).toBe(true);
      expect(
        normalizeFlow({ name: 'X', stop_on_agent_reply: false })
          .stopOnAgentReply
      ).toBe(false);
    });
  });

  describe('inbox binding', () => {
    it('normalises missing inboxes to an empty binding', () => {
      const flow = normalizeFlow({
        id: 1,
        name: 'F',
        event_name: 'deal_created',
      });
      expect(flow.inboxIds).toEqual([]);
    });

    it('normalises stored inbox ids to numbers', () => {
      const flow = normalizeFlow({
        id: 1,
        name: 'F',
        event_name: 'conversation_created',
        inbox_ids: [3, '5'],
      });
      expect(flow.inboxIds).toEqual([3, 5]);
    });

    it('sends the inbox binding on create', () => {
      const params = buildFlowCreateParams({
        name: 'F',
        eventName: 'conversation_created',
        inboxIds: [3, 5],
        steps: [],
      });
      expect(params.automation_flow.inbox_ids).toEqual([3, 5]);
    });
  });

  describe('active hours', () => {
    it('normalises a missing window to a disabled default', () => {
      const flow = normalizeFlow({
        id: 1,
        name: 'F',
        event_name: 'deal_created',
      });
      expect(flow.activeHours).toEqual({
        enabled: false,
        days: [],
        start: '09:00',
        end: '18:00',
      });
    });

    it('normalises a stored window', () => {
      const flow = normalizeFlow({
        id: 1,
        name: 'F',
        event_name: 'deal_created',
        active_hours: {
          enabled: true,
          days: [1, 2],
          start: '08:00',
          end: '17:00',
        },
      });
      expect(flow.activeHours).toEqual({
        enabled: true,
        days: [1, 2],
        start: '08:00',
        end: '17:00',
      });
    });

    it('sends the window only when enabled', () => {
      const disabled = buildFlowCreateParams({
        name: 'F',
        eventName: 'deal_created',
        activeHours: {
          enabled: false,
          days: [1],
          start: '09:00',
          end: '18:00',
        },
        steps: [],
      });
      expect(disabled.automation_flow.active_hours).toBeNull();

      const enabled = buildFlowCreateParams({
        name: 'F',
        eventName: 'deal_created',
        activeHours: {
          enabled: true,
          days: [1, 2],
          start: '09:00',
          end: '18:00',
        },
        steps: [],
      });
      expect(enabled.automation_flow.active_hours).toEqual({
        enabled: true,
        days: [1, 2],
        start: '09:00',
        end: '18:00',
      });
    });
  });

  describe('goto and end steps', () => {
    it('normalises a goto step, keeping its destination label in the payload', () => {
      const step = normalizeStep({ kind: 'goto', payload: { label: 'retry' } });
      expect(step).toMatchObject({
        kind: 'goto',
        label: '',
        payload: { label: 'retry' },
      });
    });

    it('normalises an end step with no payload', () => {
      const step = normalizeStep({ kind: 'end', payload: {} });
      expect(step).toMatchObject({ kind: 'end', label: '', payload: {} });
    });

    it('pulls a top-level step name out of the payload into label', () => {
      const step = normalizeStep({
        kind: 'message',
        payload: { content: 'Hi', content_type: 'text', label: 'welcome' },
      });
      expect(step.label).toBe('welcome');
      expect(step.payload.label).toBeUndefined();
    });

    it('builds fresh goto and end steps', () => {
      expect(buildGotoStep()).toMatchObject({
        kind: 'goto',
        payload: { label: '' },
      });
      expect(buildEndStep()).toMatchObject({ kind: 'end', payload: {} });
    });

    it('sends a step name inside its payload and a goto destination verbatim', () => {
      const params = buildFlowCreateParams({
        name: 'F',
        eventName: 'deal_created',
        steps: [
          {
            ...buildMessageStep(),
            label: 'welcome',
            payload: { content: 'Hi', content_type: 'text' },
          },
          { ...buildGotoStep('welcome'), payload: { label: 'welcome' } },
          { ...buildEndStep() },
        ],
      });

      const [first, second, third] = params.automation_flow.steps;
      expect(first.payload.label).toBe('welcome');
      expect(second).toEqual({ kind: 'goto', payload: { label: 'welcome' } });
      expect(third).toEqual({ kind: 'end', payload: {} });
    });

    it('does not send a name for a step with no label', () => {
      const params = buildFlowUpdateParams({
        name: 'F',
        eventName: 'deal_created',
        steps: [{ ...buildWaitStep(30), label: '' }],
      });
      expect(params.automation_flow.steps[0].payload.label).toBeUndefined();
    });
  });

  describe('survey steps', () => {
    it('normalises a survey step with no payload', () => {
      const step = normalizeStep({ kind: 'survey', payload: {} });
      expect(step).toMatchObject({ kind: 'survey', label: '', payload: {} });
    });

    it('builds a fresh survey step', () => {
      expect(buildSurveyStep()).toMatchObject({
        kind: 'survey',
        label: '',
        payload: {},
      });
    });

    it('serialises a survey step, carrying only an optional name', () => {
      const params = buildFlowCreateParams({
        name: 'F',
        eventName: 'conversation_created',
        steps: [
          { ...buildSurveyStep(), label: 'feedback' },
          { ...buildSurveyStep() },
        ],
      });

      expect(params.automation_flow.steps[0]).toEqual({
        kind: 'survey',
        payload: { label: 'feedback' },
      });
      expect(params.automation_flow.steps[1]).toEqual({
        kind: 'survey',
        payload: {},
      });
    });
  });

  describe('canvas positions', () => {
    it('reads saved coordinates back from the API step', () => {
      const step = normalizeStep({
        kind: 'action',
        payload: { action_name: 'create_task', action_params: [] },
        position_x: 120,
        position_y: 240,
      });
      expect(step.positionX).toBe(120);
      expect(step.positionY).toBe(240);
    });

    it('leaves coordinates null when the step was never placed', () => {
      const step = normalizeStep({ kind: 'action', payload: {} });
      expect(step.positionX).toBeNull();
      expect(step.positionY).toBeNull();
    });

    it('sends coordinates as columns and omits them when unplaced', () => {
      const placed = buildFlowCreateParams({
        name: 'F',
        eventName: 'deal_created',
        steps: [{ ...buildWaitStep(30), positionX: 40, positionY: 80 }],
      });
      expect(placed.automation_flow.steps[0].position_x).toBe(40);
      expect(placed.automation_flow.steps[0].position_y).toBe(80);

      const unplaced = buildFlowCreateParams({
        name: 'F',
        eventName: 'deal_created',
        steps: [{ ...buildWaitStep(30) }],
      });
      expect(unplaced.automation_flow.steps[0].position_x).toBeUndefined();
    });
  });

  describe('layoutSteps', () => {
    it('centers unplaced steps and keeps saved coordinates', () => {
      const steps = [
        { stepKey: 'a', positionX: null, positionY: null },
        { stepKey: 'b', positionX: 300, positionY: 50 },
      ];
      const laid = layoutSteps(steps);
      expect(laid[0]).toMatchObject({
        positionX: AUTO_LAYOUT_CENTER_X,
        positionY: AUTO_LAYOUT_START_Y,
      });
      expect(laid[1]).toMatchObject({ positionX: 300, positionY: 50 });
    });

    it('places each unplaced step one gap below the previous index', () => {
      const laid = layoutSteps([
        { stepKey: 'a', positionX: null, positionY: null },
        { stepKey: 'b', positionX: null, positionY: null },
      ]);
      expect(laid[1].positionY).toBe(AUTO_LAYOUT_START_Y + AUTO_LAYOUT_Y_GAP);
    });
  });

  describe('computeEdges', () => {
    it('links each step to the next, and a goto to its named target', () => {
      const steps = [
        { stepKey: 'a', kind: 'message', label: 'top', payload: {} },
        { stepKey: 'b', kind: 'goto', label: '', payload: { label: 'top' } },
      ];
      expect(computeEdges(steps)).toEqual([
        { from: 'a', to: 'b', kind: 'flow' },
        { from: 'b', to: 'a', kind: 'jump' },
      ]);
    });

    it('gives an end step no outgoing edge', () => {
      const steps = [
        { stepKey: 'a', kind: 'end', label: '', payload: {} },
        { stepKey: 'b', kind: 'message', label: '', payload: {} },
      ];
      expect(computeEdges(steps)).toEqual([]);
    });

    it('drops a goto whose label matches no step', () => {
      const steps = [
        { stepKey: 'a', kind: 'goto', label: '', payload: { label: 'ghost' } },
      ];
      expect(computeEdges(steps)).toEqual([]);
    });
  });

  describe('orderByPosition', () => {
    it('orders steps by their vertical position', () => {
      const ordered = orderByPosition([
        { stepKey: 'b', positionY: 200 },
        { stepKey: 'a', positionY: 0 },
      ]);
      expect(ordered.map(step => step.stepKey)).toEqual(['a', 'b']);
    });
  });
});
