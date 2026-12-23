import { channelState, isWorking } from '../agentReadiness';

const agent = (blockers, state = 'answering') => ({
  readiness: {
    state: blockers[0] || state,
    blockers,
    channels: [{ id: 7, state }],
  },
});

describe('agentReadiness', () => {
  it('never says a channel answers while its agent is stopped', () => {
    expect(channelState(agent([]), 7)).toBe('answering');
    expect(channelState(agent(['company_paused']), 7)).toBe('held');
    expect(channelState(agent(['agent_off'], 'suggesting'), 7)).toBe('held');
    expect(channelState(agent(['company_paused'], 'no_hours'), 7)).toBe(
      'no_hours'
    );
  });

  it('counts an agent as working only when the server says so', () => {
    expect(isWorking(agent([]))).toBe(true);
    expect(isWorking(agent(['company_paused']))).toBe(false);
    expect(isWorking({ enabled: true })).toBe(false);
  });
});
