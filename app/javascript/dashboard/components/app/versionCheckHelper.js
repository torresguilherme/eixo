import semver from 'semver';

export const hasAnUpdateAvailable = (latestVersion, currentVersion) => {
  if (!semver.valid(latestVersion) || !semver.valid(currentVersion)) {
    return false;
  }
  // EIXO ships its own release line, while the version published by the
  // upstream update feed belongs to a different product and is not comparable
  // (e.g. EIXO 0.3.0 against Chatwoot 4.x). Only surface an update when both
  // versions share the same major line.
  if (semver.major(latestVersion) !== semver.major(currentVersion)) {
    return false;
  }
  return semver.lt(currentVersion, latestVersion);
};
