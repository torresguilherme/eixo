import {
  connectSteps,
  disconnectAfter,
  duplicateStep,
  fitTransform,
  flowIssues,
  stageConditions,
  stageFilterOf,
} from '../flowGraph';

const step = (stepKey, kind = 'message', extra = {}) => ({
  stepKey,
  kind,
  label: '',
  positionX: 0,
  positionY: 0,
  payload: kind === 'message' ? { content: 'Olá' } : {},
  ...extra,
});
const keys = steps => steps.map(item => item.stepKey);
const codes = steps => flowIssues(steps).map(issue => issue.code);

describe('flowGraph', () => {
  describe('connectSteps', () => {
    it('moves the target right after the source, the order the runtime walks', () => {
      const steps = [step('a'), step('b'), step('c')];
      expect(keys(connectSteps(steps, 'a', 'c'))).toEqual(['a', 'c', 'b']);
      expect(keys(connectSteps(steps, 'c', 'a'))).toEqual(['b', 'c', 'a']);
    });

    it('keeps the list when the target already follows or is the source', () => {
      const steps = [step('a'), step('b')];
      expect(connectSteps(steps, 'a', 'b')).toBe(steps);
      expect(connectSteps(steps, 'a', 'a')).toBe(steps);
    });
  });

  describe('disconnectAfter', () => {
    it('inserts an end step after the source, so it no longer continues', () => {
      const result = disconnectAfter([step('a'), step('b')], 'a');
      expect(result.map(item => item.kind)).toEqual([
        'message',
        'end',
        'message',
      ]);
    });

    it('does nothing for the last step or a step that does not fall through', () => {
      const steps = [step('a'), step('g', 'goto'), step('b')];
      expect(disconnectAfter(steps, 'b')).toBe(steps);
      expect(disconnectAfter(steps, 'g')).toBe(steps);
    });
  });

  describe('duplicateStep', () => {
    it('places an independent copy right after the step, without its name', () => {
      const steps = [step('a', 'message', { label: 'inicio' }), step('b')];
      const { steps: result, key } = duplicateStep(steps, 'a');
      expect(result).toHaveLength(3);
      expect(result[1].stepKey).toBe(key);
      expect(result[1].label).toBe('');
      result[1].payload.content = 'Outra';
      expect(steps[0].payload.content).toBe('Olá');
    });
  });

  describe('flowIssues', () => {
    it('blocks an empty flow and empty messages', () => {
      expect(codes([])).toEqual(['NO_STEPS']);
      expect(
        codes([step('a', 'message', { payload: { content: ' ' } })])
      ).toEqual(['EMPTY_MESSAGE']);
    });

    it('flags a jump to a missing step', () => {
      expect(
        codes([step('g', 'goto', { payload: { label: 'nada' } })])
      ).toContain('BROKEN_JUMP');
    });

    it('flags a loop back with no wait or question, and allows one with a wait', () => {
      const tight = [
        step('a', 'message', { label: 'volta' }),
        step('g', 'goto', { payload: { label: 'volta' } }),
      ];
      expect(codes(tight)).toContain('LOOP_WITHOUT_PAUSE');

      const paused = [
        step('a', 'message', { label: 'volta' }),
        step('w', 'wait', { payload: { minutes: 60 } }),
        step('g', 'goto', { payload: { label: 'volta' } }),
      ];
      expect(codes(paused)).not.toContain('LOOP_WITHOUT_PAUSE');
    });

    it('treats a condition with a wait in a branch as a possible pause', () => {
      const steps = [
        step('a', 'message', { label: 'volta' }),
        step('i', 'if', {
          payload: {
            conditions: [{ attribute_key: 'value' }],
            then: [{ kind: 'wait', payload: { minutes: 10 } }],
            else: [],
          },
        }),
        step('g', 'goto', { payload: { label: 'volta' } }),
      ];
      expect(codes(steps)).not.toContain('LOOP_WITHOUT_PAUSE');
    });

    it('warns about steps after an end that nothing jumps to', () => {
      const issues = flowIssues([step('a'), step('e', 'end'), step('b')]);
      expect(issues).toEqual([
        { level: 'warning', code: 'UNREACHABLE', stepKey: 'b' },
      ]);
    });

    it('does not warn about a step after an end that a jump reaches', () => {
      const steps = [
        step('a'),
        step('w', 'wait', { payload: { minutes: 5 } }),
        step('g', 'goto', { payload: { label: 'fim' } }),
        step('b', 'message', { label: 'fim' }),
      ];
      expect(codes(steps)).toEqual([]);
    });
  });

  describe('fitTransform', () => {
    it('never zooms past 100% and centers the drawing', () => {
      const result = fitTransform(
        { minX: 0, minY: 0, maxX: 200, maxY: 200 },
        { width: 1000, height: 800 }
      );
      expect(result.scale).toBe(1);
      expect(result.pan.x).toBe(400);
    });

    it('zooms out to fit a tall flow, down to the minimum', () => {
      const result = fitTransform(
        { minX: 0, minY: 0, maxX: 256, maxY: 4000 },
        { width: 1000, height: 800 }
      );
      expect(result.scale).toBeLessThan(1);
      expect(result.scale).toBeGreaterThanOrEqual(0.4);
    });
  });

  describe('stage filter', () => {
    it('sets, replaces and clears the stage condition, keeping the others', () => {
      const other = {
        attribute_key: 'value',
        filter_operator: 'is_greater_than',
        values: [10],
      };
      const withStage = stageConditions('7', [other]);
      expect(stageFilterOf(withStage)).toBe(7);
      expect(withStage).toContainEqual(other);

      const replaced = stageConditions(9, withStage);
      expect(stageFilterOf(replaced)).toBe(9);
      expect(replaced).toHaveLength(2);

      expect(stageConditions(null, replaced)).toEqual([other]);
    });

    it('warns when a stage-change flow has no stage filter', () => {
      const steps = [step('a')];
      const warn = options =>
        flowIssues(steps, options).map(issue => issue.code);
      expect(warn({ eventName: 'deal_stage_changed' })).toContain(
        'ANY_STAGE_CHANGE'
      );
      expect(
        warn({
          eventName: 'deal_stage_changed',
          conditions: stageConditions(3),
        })
      ).not.toContain('ANY_STAGE_CHANGE');
      expect(warn({ eventName: 'deal_won' })).not.toContain('ANY_STAGE_CHANGE');
    });
  });
});
