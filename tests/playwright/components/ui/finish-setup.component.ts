import { Page } from '@playwright/test';
import { copy } from '@utils/copy';

export class FinishSetup {
  constructor(private page: Page) {}

  getPageHeading() {
    return this.page.getByRole('heading', {
      name: copy('inboxMgmt', 'INBOX_MGMT.FINISH.TITLE'),
      exact: true,
    });
  }

  getGoToInboxButton() {
    return this.page.getByRole('button', { name: /go to inbox|view inbox/i });
  }

  getMoreSettingsButton() {
    return this.page.getByRole('button', { name: /more settings|settings/i });
  }

  getWebhookUrl() {
    return this.page.locator('code, pre').filter({ hasText: /http/i }).first();
  }

  async goToInbox() {
    await this.getGoToInboxButton().click();
  }

  async goToSettings() {
    await this.getMoreSettingsButton().click();
  }
}
