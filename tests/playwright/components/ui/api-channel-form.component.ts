import { Page } from '@playwright/test';
import { copy } from '@utils/copy';

export class ApiChannelForm {
  constructor(private page: Page) {}

  getChannelNameInput() {
    return this.page.getByRole('textbox', { name: copy('inboxMgmt', 'INBOX_MGMT.ADD.API_CHANNEL.CHANNEL_NAME.LABEL') });
  }

  getWebhookUrlInput() {
    return this.page.getByRole('textbox', { name: copy('inboxMgmt', 'INBOX_MGMT.ADD.API_CHANNEL.WEBHOOK_URL.LABEL') });
  }

  getSubmitButton() {
    return this.page.getByRole('button', { name: copy('inboxMgmt', 'INBOX_MGMT.ADD.API_CHANNEL.SUBMIT_BUTTON') });
  }

  async fillChannelName(name: string) {
    await this.getChannelNameInput().fill(name);
  }

  async fillWebhookUrl(url: string) {
    await this.getWebhookUrlInput().fill(url);
  }

  async submitForm() {
    await this.getSubmitButton().click();
  }

  async createApiChannel(channelName: string, webhookUrl?: string) {
    await this.fillChannelName(channelName);
    if (webhookUrl) {
      await this.fillWebhookUrl(webhookUrl);
    }
    await this.submitForm();
  }

  getValidationError() {
    return this.page.locator('.message, .error-message').first();
  }
}
