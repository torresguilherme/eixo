import { AUTH_FAILURE, authFailure } from '../authErrors';

describe('authFailure', () => {
  it('reads a missing answer or a server fault as a connection problem', () => {
    expect(authFailure(new Error('Network Error'))).toBe(
      AUTH_FAILURE.CONNECTION
    );
    expect(authFailure({ response: { status: 502 } })).toBe(
      AUTH_FAILURE.CONNECTION
    );
  });

  it('tells too many attempts from a refusal', () => {
    expect(authFailure({ response: { status: 429 } })).toBe(
      AUTH_FAILURE.RATE_LIMIT
    );
    expect(authFailure({ response: { status: 401 } })).toBe(
      AUTH_FAILURE.REFUSED
    );
  });

  it('looks through an error that was wrapped by the API layer', () => {
    const error = new Error('refused', {
      cause: { response: { status: 422 } },
    });
    expect(authFailure(error)).toBe(AUTH_FAILURE.REFUSED);
  });
});
