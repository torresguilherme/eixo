import { Page } from '@playwright/test';
import { copy } from '@utils/copy';

export class AgentPage {
  private page: Page;

  constructor(page: Page) {
    this.page = page;
  }

  async navigate(accountId: number = 1) {
    await this.page.goto(`/app/accounts/${accountId}/settings/agents/list`);
  }

  getPageHeading() {
    return this.page.getByRole('heading', { name: copy('agentMgmt', 'AGENT_MGMT.HEADER'), level: 1 });
  }

  getDescriptionText() {
    return this.page.getByText(
      copy('agentMgmt', 'AGENT_MGMT.DESCRIPTION')
    );
  }

  getLearnLink() {
    return this.page.getByRole('link', { name: copy('agentMgmt', 'AGENT_MGMT.LEARN_MORE') });
  }

  getAddAgentButton() {
    return this.page.getByRole('button', { name: copy('agentMgmt', 'AGENT_MGMT.HEADER_BTN_TXT') });
  }

  async openAddAgentModal() {
    await this.getAddAgentButton().click();
  }
}
