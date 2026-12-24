export const AUTH_FAILURE = {
  CONNECTION: 'connection',
  RATE_LIMIT: 'rate_limit',
  REFUSED: 'refused',
};

// Tells a problem with the network or the server from an answer the server gave,
// so a dropped connection never reads as a wrong password.
export const authFailure = error => {
  const status = (error?.response || error?.cause?.response)?.status;
  if (!status || status >= 500) return AUTH_FAILURE.CONNECTION;
  return status === 429 ? AUTH_FAILURE.RATE_LIMIT : AUTH_FAILURE.REFUSED;
};
