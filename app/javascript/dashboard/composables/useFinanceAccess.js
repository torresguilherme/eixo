import { computed } from 'vue';
import { usePolicy } from 'dashboard/composables/usePolicy';
import {
  ADMINISTRATOR_ROLE,
  FINANCE_PERMISSIONS,
} from 'dashboard/constants/permissions';

/**
 * What the current user may do in Finance. Administrators do everything; an
 * agent does what an administrator allowed in the agent settings. The server
 * checks the same permissions: this only decides what is worth showing.
 */
export function useFinanceAccess() {
  const { checkPermissions } = usePolicy();
  const allows = permission =>
    computed(() => checkPermissions([ADMINISTRATOR_ROLE, permission]));

  return {
    canViewFinance: allows(FINANCE_PERMISSIONS.VIEW),
    canManageFinance: allows(FINANCE_PERMISSIONS.MANAGE),
    canConfirmFinance: allows(FINANCE_PERMISSIONS.CONFIRM),
    canCorrectFinance: allows(FINANCE_PERMISSIONS.CORRECT),
    canExportFinance: allows(FINANCE_PERMISSIONS.EXPORT),
  };
}
