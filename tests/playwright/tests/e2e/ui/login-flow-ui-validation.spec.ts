import { test, expect } from '@playwright/test';
import { Login } from '@components/ui';
import { copy, HOME_URL } from '@utils/copy';
import { TEST_EMAIL, TEST_PASSWORD } from '@utils/credentials';

const INVALID_PASSWORD = 'Password';

test.describe('Login page', () => {
  let loginComponent: Login;

  test.beforeEach(async ({ page }) => {
    loginComponent = new Login(page);
    await loginComponent.navigate();
  });

  test('should allow user to login with valid credentials', async ({
    page,
  }) => {
    await loginComponent.login(TEST_EMAIL, TEST_PASSWORD);
    await expect(page).toHaveURL(HOME_URL);
  });

  test('renders all critical components', async ({ page }) => {
    await expect(page).toHaveTitle(/^EIXO/);
    await expect(loginComponent.getLoginHeading()).toBeVisible();

    const emailInput = loginComponent.getEmailInput();
    await expect(emailInput).toBeVisible();
    await expect(emailInput).toHaveAttribute('name', 'email_address');
    await expect(page.getByText(copy('login', 'LOGIN.EMAIL.LABEL'), { exact: true })).toBeVisible();

    const passwordInput = loginComponent.getPasswordInput();
    await expect(passwordInput).toBeVisible();
    await expect(passwordInput).toHaveAttribute('type', 'password');
    await expect(page.getByText(
        `${copy('login', 'LOGIN.PASSWORD.LABEL')}${copy('login', 'LOGIN.FORGOT_PASSWORD')}`
      )).toBeVisible();

    const togglePasswordButton = page.getByRole('button', {
      name: copy('generalSettings', 'COMMON.SHOW_PASSWORD'),
    });
    await expect(togglePasswordButton).toBeVisible();
    await expect(togglePasswordButton).toHaveAttribute('type', 'button');
    await expect(togglePasswordButton.locator('.i-lucide-eye')).toBeVisible();

    const forgotPasswordLink = loginComponent.getForgotPasswordLink();
    await expect(forgotPasswordLink).toBeVisible();
    await expect(forgotPasswordLink).toHaveAttribute(
      'href',
      '/app/auth/reset/password'
    );

    const loginButton = loginComponent.getLoginButton();
    await expect(loginButton).toBeVisible();
    await expect(loginButton).toHaveAttribute('type', 'submit');
  });

  test('should show error for invalid password', async ({ page }) => {
    await loginComponent.login(TEST_EMAIL, INVALID_PASSWORD);

    await expect(
      page.getByText(copy('login', 'LOGIN.API.UNAUTH'))
    ).toBeVisible();

    await expect(page).toHaveURL(/\/app\/login/);
  });
});
