/**
 * Composable for branding-related utilities
 * Provides methods to customize text with installation-specific branding
 */
import { useMapGetter } from 'dashboard/composables/store.js';

export function useBranding() {
  const globalConfig = useMapGetter('globalConfig/get');
  /**
   * Replaces "Chatwoot" (any casing) and "EIXO" in text with the installation name from
   * global config
   * @param {string} text - The text to process
   * @returns {string} - Text with "Chatwoot" replaced by installation name
   */
  const replaceInstallationName = text => {
    if (!text) return text;

    const installationName = globalConfig.value?.installationName;
    if (!installationName) return text;

    // EIXO ships its own name in the locales; keep Chatwoot for upstream strings.
    return text
      .replace(/chatwoot/gi, installationName)
      .replace(/\bEIXO\b/g, installationName);
  };

  return {
    replaceInstallationName,
  };
}
