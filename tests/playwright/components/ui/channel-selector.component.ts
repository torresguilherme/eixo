import { Page } from '@playwright/test';
import { copy } from '@utils/copy';

export class ChannelSelector {
  constructor(private page: Page) {}

  getPageHeading() {
    return this.page.getByRole('heading', { name: copy('inboxMgmt', 'INBOX_MGMT.CREATE_FLOW.CHANNEL.TITLE') });
  }

  getApiChannelCard() {
    return this.page.getByRole('button', { name: copy('inboxMgmt', 'INBOX_MGMT.ADD.AUTH.CHANNEL.API.DESCRIPTION') });
  }

  getWebsiteChannelCard() {
    return this.page.getByRole('button', { name: copy('inboxMgmt', 'INBOX_MGMT.ADD.AUTH.CHANNEL.WEBSITE.DESCRIPTION') });
  }

  async selectApiChannel() {
    await this.getApiChannelCard().click();
  }

  async selectWebsiteChannel() {
    await this.getWebsiteChannelCard().click();
  }
}
