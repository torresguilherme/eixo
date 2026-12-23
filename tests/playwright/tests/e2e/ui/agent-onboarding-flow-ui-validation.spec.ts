import { test, expect } from '@playwright/test';
import { AddAgentModal, AgentPage, Login } from '@components/ui';
import { copy, HOME_URL } from '@utils/copy';
import { TEST_EMAIL, TEST_PASSWORD } from '@utils/credentials';


test.describe('Agent Onboarding - UI', () => {
  let loginComponent: Login;
  let agentPage: AgentPage;
  let addAgentModal: AddAgentModal;

  test.beforeEach(async ({ page }) => {
    loginComponent = new Login(page);
    agentPage = new AgentPage(page);
    addAgentModal = new AddAgentModal(page);

    await loginComponent.navigate();
    await loginComponent.login(TEST_EMAIL, TEST_PASSWORD);

    await expect(page).toHaveURL(HOME_URL);
    const accountId = Number(page.url().match(/\/app\/accounts\/(\d+)\//)![1]);
    await agentPage.navigate(accountId);
  });

  test('should validate all UI elements on agents page', async ({ page }) => {
    await expect(agentPage.getPageHeading()).toBeVisible();
    await expect(agentPage.getDescriptionText()).toBeVisible();

    // EIXO has no article about roles yet, and must not send people to Chatwoot's.
    await expect(agentPage.getLearnLink()).toHaveCount(0);
    await expect(page.locator('a[href*="chwt.app"]')).toHaveCount(0);

    await expect(agentPage.getAddAgentButton()).toBeVisible();
    await agentPage.openAddAgentModal();

    await expect(addAgentModal.getModalTitle()).toBeVisible();
    await expect(addAgentModal.getModalTitle()).toHaveText(copy('agentMgmt', 'AGENT_MGMT.ADD.TITLE'));

    await expect(addAgentModal.getAgentNameInput()).toBeVisible();
    await expect(addAgentModal.getEmailInput()).toBeVisible();
    await expect(addAgentModal.getRoleCombobox()).toBeVisible();
    await expect(addAgentModal.getSubmitButton()).toBeVisible();
    await expect(addAgentModal.getCancelButton()).toBeVisible();

    await expect(addAgentModal.getSubmitButton()).toBeDisabled();

    await addAgentModal.getAgentNameInput().fill('Test');
    await expect(addAgentModal.getSubmitButton()).toBeDisabled();

    await addAgentModal.getAgentNameInput().clear();
    await addAgentModal.getEmailInput().fill('test@example.com');
    await expect(addAgentModal.getSubmitButton()).toBeDisabled();

    await addAgentModal.getAgentNameInput().fill('Test');
    await expect(addAgentModal.getSubmitButton()).toBeEnabled();

    await addAgentModal.cancelForm();
    await expect(addAgentModal.getModalTitle()).toBeHidden();
  });
});
