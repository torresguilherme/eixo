// How each readiness state (AiAgents::Readiness, the server's single answer to "can it
// reply now?") looks and what solves it.
const TONES = {
  answering: 'teal',
  suggesting: 'teal',
  waiting_hours: 'slate',
  held: 'slate',
  agent_off: 'slate',
  channel_off: 'slate',
  company_paused: 'ruby',
  provider_refused: 'ruby',
};

const DOTS = {
  teal: 'bg-n-teal-9',
  slate: 'bg-n-slate-8',
  ruby: 'bg-n-ruby-9',
  amber: 'bg-n-amber-9',
};

// Section of the central where the state is solved; the others are solved in place.
const SECTIONS = {
  no_channel: 'channels',
  no_provider: 'channels',
  provider_refused: 'channels',
  channel_off: 'channels',
  no_hours: 'channels',
  limit_account: 'channels',
  monthly_calls: 'channels',
  monthly_tokens: 'channels',
  monthly_amount: 'channels',
  monthly_price_unknown: 'channels',
};

export const readinessState = agent => agent?.readiness?.state || 'unknown';
export const readinessKey = (state, part) =>
  `AI_AGENT.READINESS.${state.toUpperCase()}.${part}`;
export const readinessTone = state => TONES[state] || 'amber';
export const readinessDot = state => DOTS[readinessTone(state)];
export const readinessSection = state => SECTIONS[state] || null;
// A channel set to answer does nothing while its agent is stopped ("held").
export const channelState = (agent, id) => {
  const { blockers = [], channels = [] } = agent?.readiness || {};
  const state = channels.find(channel => channel.id === id)?.state;
  return blockers.length && ['answering', 'suggesting'].includes(state)
    ? 'held'
    : state;
};
export const isWorking = agent =>
  ['answering', 'suggesting'].includes(readinessState(agent));
