import { Page } from '@playwright/test';
import { copy } from '@utils/copy';

export class AddAgentModal {
  private page: Page;

  constructor(page: Page) {
    this.page = page;
  }

  getModalTitle() {
    return this.page.locator('[data-test-id="modal-header-title"]');
  }

  getAgentNameInput() {
    return this.page.getByRole('textbox', { name: copy('agentMgmt', 'AGENT_MGMT.ADD.FORM.NAME.LABEL') });
  }

  getEmailInput() {
    return this.page.getByRole('textbox', { name: copy('agentMgmt', 'AGENT_MGMT.ADD.FORM.EMAIL.LABEL') });
  }

  getRoleCombobox() {
    return this.page.getByRole('combobox', { name: copy('agentMgmt', 'AGENT_MGMT.ADD.FORM.AGENT_TYPE.LABEL') });
  }

  getSubmitButton() {
    return this.page.locator('form').getByRole('button', { name: copy('agentMgmt', 'AGENT_MGMT.ADD.FORM.SUBMIT') });
  }

  getCancelButton() {
    return this.page.getByRole('button', { name: copy('agentMgmt', 'AGENT_MGMT.ADD.CANCEL_BUTTON_TEXT') });
  }

  getSuccessMessage() {
    return this.page.getByText(copy('agentMgmt', 'AGENT_MGMT.ADD.API.SUCCESS_MESSAGE'));
  }

  async fillAgentName(name: string) {
    await this.getAgentNameInput().fill(name);
    await this.page.waitForTimeout(1000);
  }

  async fillEmail(email: string) {
    await this.getEmailInput().fill(email);
    await this.page.waitForTimeout(1000);
  }

  async submitForm() {
    await this.getSubmitButton().click();
  }

  async cancelForm() {
    await this.getCancelButton().click();
  }

  async createAgent(name: string, email: string) {
    await this.fillAgentName(name);
    await this.fillEmail(email);
    await this.submitForm();
  }
}
