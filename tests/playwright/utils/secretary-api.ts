import { APIRequestContext, APIResponse, expect } from '@playwright/test';

// Shared client for the secretary-flow end-to-end test.
//
// The flow talks to the real EIXO API with an account administrator's
// `api_access_token`, exactly like an integration would. The credentials come
// from the environment so the same test runs against a local stack or the CI
// stack without code changes.
export const API_TOKEN = process.env.TEST_API_TOKEN ?? '';
export const ACCOUNT_ID = Number(process.env.TEST_ACCOUNT_ID ?? 0);

export interface ApiContext {
  token: string;
  accountId: number;
}

export function apiContext(): ApiContext {
  if (!API_TOKEN) {
    throw new Error(
      'TEST_API_TOKEN is not set. Run `bin/e2e-seed-token` (or the CI seed step) first.'
    );
  }
  if (!ACCOUNT_ID) {
    throw new Error(
      'TEST_ACCOUNT_ID is not set. Run `bin/e2e-seed-token` (or the CI seed step) first.'
    );
  }
  return { token: API_TOKEN, accountId: ACCOUNT_ID };
}

export function accountPath(path: string): string {
  return `/api/v1/accounts/${apiContext().accountId}${path}`;
}

export async function api(
  request: APIRequestContext,
  method: 'get' | 'post' | 'patch' | 'put' | 'delete',
  path: string,
  data?: unknown
): Promise<APIResponse> {
  return request[method](path, {
    headers: {
      'Content-Type': 'application/json',
      api_access_token: apiContext().token,
    },
    data,
  });
}

// Calls the endpoint, asserts a 2xx response and returns the parsed body.
export async function apiOk(
  request: APIRequestContext,
  method: 'get' | 'post' | 'patch' | 'put' | 'delete',
  path: string,
  data?: unknown
): Promise<ApiPayload> {
  const response = await api(request, method, path, data);
  const body = await response.text();
  expect(
    response.ok(),
    `${method.toUpperCase()} ${path} returned ${response.status()}: ${body}`
  ).toBeTruthy();
  return body ? (JSON.parse(body) as ApiPayload) : {};
}

// EIXO API responses are JSON objects; tests read into the `payload` key. The
// shape varies per endpoint, so this is the single JSON boundary of the suite.
// eslint-disable-next-line @typescript-eslint/no-explicit-any
export type ApiPayload = Record<string, any>;

// A fresh account has CRM enabled but no pipeline yet, so the first thing the
// secretaria does is set one up. Returns an existing pipeline when there is
// one (a seeded account), otherwise creates a default pipeline with an open
// stage, which is what the deal needs.
export async function ensurePipeline(request: APIRequestContext): Promise<{
  id: number;
  pipeline_stages: { id: number; name: string; position: number }[];
}> {
  const existing = await apiOk(request, 'get', accountPath('/pipelines'));
  if (existing.payload.length > 0) {
    return existing.payload[0];
  }

  const pipeline = await apiOk(request, 'post', accountPath('/pipelines'), {
    pipeline: { name: 'Vendas', is_default: true },
  });
  await apiOk(request, 'post', accountPath(`/pipelines/${pipeline.payload.id}/pipeline_stages`), {
    pipeline_stage: { name: 'Negociação', stage_type: 'open', probability: 50 },
  });

  return (await apiOk(request, 'get', accountPath(`/pipelines/${pipeline.payload.id}`))).payload;
}
