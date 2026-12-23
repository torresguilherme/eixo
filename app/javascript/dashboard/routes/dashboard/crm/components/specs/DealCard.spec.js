import { onTestFinished } from 'vitest';
import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import DealCard from '../DealCard.vue';

withFullI18n();

const DAY = 24 * 60 * 60 * 1000;
const seconds = date => Math.floor(date.getTime() / 1000);

const buildDeal = overrides => ({
  id: 1,
  name: 'Acme renewal',
  value: 1234.5,
  currency: 'USD',
  status: 'open',
  // An instant at midday UTC (2024-06-15), the same calendar day from UTC-12
  // to UTC+11, so the card date does not depend on the machine's time zone.
  updatedAt: 1718452800,
  contact: { name: 'Ada Lovelace', email: 'ada@example.com' },
  company: { name: 'Acme' },
  assignee: { name: 'Grace Hopper', thumbnail: '' },
  ...overrides,
});

const buildInsights = overrides => ({
  stageEnteredAt: seconds(new Date(Date.now() - 2 * DAY)),
  openTasksCount: 1,
  ...overrides,
});

const mountCard = deal => mount(DealCard, { props: { deal } });

describe('DealCard', () => {
  it('renders name, value, relation line and update date', () => {
    const wrapper = mountCard(buildDeal());

    expect(wrapper.text()).toContain('Acme renewal');
    expect(wrapper.text()).toContain('1,234.5');
    expect(wrapper.text()).toContain('Ada Lovelace');
    expect(wrapper.text()).toContain('Acme');
    expect(wrapper.text()).toContain('2024');
  });

  it('marks closed deals as locked', () => {
    expect(mountCard(buildDeal({ status: 'won' })).classes()).toContain(
      'crm-deal-locked'
    );
    expect(mountCard(buildDeal({ status: 'open' })).classes()).not.toContain(
      'crm-deal-locked'
    );
  });

  it('emits the deal on click', async () => {
    const deal = buildDeal();
    const wrapper = mountCard(deal);

    await wrapper.trigger('click');

    expect(wrapper.emitted('click')).toEqual([[deal]]);
  });

  describe('next task', () => {
    it('shows an overdue task in red with the Overdue label', () => {
      const deal = buildDeal({
        boardInsights: buildInsights({
          nextTaskTitle: 'Call the client',
          nextTaskDueAt: seconds(new Date(Date.now() - 3 * DAY)),
        }),
      });

      const wrapper = mountCard(deal);
      const task = wrapper.find('.bg-n-ruby-2');

      expect(task.exists()).toBe(true);
      expect(task.text()).toContain('Call the client');
      expect(task.text()).toContain('Overdue');
    });

    it('shows a task due later today as Today', () => {
      // Pin the clock to midday: one hour ahead must still be today, which
      // is not true when the suite runs in the last hour of the day.
      vi.useFakeTimers({ toFake: ['Date'] });
      vi.setSystemTime(new Date(2026, 11, 22, 12, 0, 0));
      onTestFinished(() => vi.useRealTimers());
      const deal = buildDeal({
        boardInsights: buildInsights({
          nextTaskTitle: 'Send the quote',
          nextTaskDueAt: seconds(new Date(Date.now() + 60 * 60 * 1000)),
        }),
      });

      const wrapper = mountCard(deal);
      const task = wrapper.find('.bg-n-amber-2');

      expect(task.exists()).toBe(true);
      expect(task.text()).toContain('Send the quote');
      expect(task.text()).toContain('Today');
    });

    it('shows the due date of a task still ahead', () => {
      const deal = buildDeal({
        boardInsights: buildInsights({
          nextTaskTitle: 'Follow up',
          nextTaskDueAt: seconds(new Date(Date.now() + 5 * DAY)),
        }),
      });

      const wrapper = mountCard(deal);
      const task = wrapper.find('.bg-n-alpha-1');

      expect(task.exists()).toBe(true);
      expect(task.text()).toContain('Follow up');
      expect(task.text()).not.toContain('Overdue');
      expect(task.text()).not.toContain('Today');
    });
  });

  it('asks for a next step when the open deal has no task', () => {
    const deal = buildDeal({
      boardInsights: buildInsights({ openTasksCount: 0 }),
    });

    const wrapper = mountCard(deal);

    expect(wrapper.text()).toContain('No next step: create a task');
  });

  it('shows how long the deal has been in its stage', () => {
    const deal = buildDeal({
      boardInsights: buildInsights({
        stageEnteredAt: seconds(new Date(Date.now() - 3 * DAY)),
      }),
    });

    expect(mountCard(deal).text()).toContain('3 days in stage');
  });

  it('highlights a stalled deal and explains why', () => {
    const deal = buildDeal({
      expectedCloseDate: '2999-01-01',
      boardInsights: buildInsights({
        stageEnteredAt: seconds(new Date(Date.now() - 20 * DAY)),
      }),
    });

    const wrapper = mountCard(deal);
    const age = wrapper.find('.text-n-amber-11.font-medium');

    expect(wrapper.classes()).toContain('border-n-amber-6');
    expect(age.exists()).toBe(true);
    expect(age.attributes('title')).toBe('Stuck in this stage for a long time');
  });

  it('flags an expected close date that has already passed', () => {
    const past = buildDeal({ expectedCloseDate: '2000-01-01' });
    const future = buildDeal({ expectedCloseDate: '2999-01-01' });

    const pastFlag = mountCard(past).find('span.text-n-ruby-11');
    const futureFlag = mountCard(future).find('span.text-n-ruby-11');

    expect(pastFlag.exists()).toBe(true);
    expect(futureFlag.exists()).toBe(false);
  });

  it('falls back to the update date when there is no stage age or close date', () => {
    const deal = buildDeal({
      boardInsights: buildInsights({ stageEnteredAt: null }),
    });

    expect(mountCard(deal).text()).toContain('2024');
  });

  it('shows the channel and last activity of the linked conversation', () => {
    const deal = buildDeal({
      boardInsights: buildInsights({
        lastConversation: {
          id: 4,
          channelType: 'Channel::Whatsapp',
          lastActivityAt: seconds(new Date(Date.now() - 2 * 60 * 60 * 1000)),
        },
      }),
    });

    const wrapper = mountCard(deal);
    expect(wrapper.find('.i-woot-whatsapp').exists()).toBe(true);
    expect(wrapper.text()).toMatch(/2 hours ago|há 2 horas/);
  });

  it('does not nag about a closed deal', () => {
    const deal = buildDeal({
      status: 'won',
      expectedCloseDate: '2000-01-01',
      boardInsights: buildInsights({
        stageEnteredAt: seconds(new Date(Date.now() - 20 * DAY)),
        openTasksCount: 0,
      }),
    });

    const wrapper = mountCard(deal);

    expect(wrapper.text()).not.toContain('No next step');
    expect(wrapper.classes()).not.toContain('border-n-amber-6');
  });
});
