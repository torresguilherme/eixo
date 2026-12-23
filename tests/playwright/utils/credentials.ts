// The user created by bin/e2e-seed-token.rb, unless another one is given explicitly.
export const TEST_EMAIL =
  process.env.TEST_USER_EMAIL ||
  process.env.E2E_USER_EMAIL ||
  'admin@chatwoot.com';

export const TEST_PASSWORD =
  process.env.TEST_USER_PASSWORD ||
  process.env.E2E_USER_PASSWORD ||
  'Password123@#';
