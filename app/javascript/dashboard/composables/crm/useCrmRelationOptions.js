import { ref } from 'vue';
import ContactAPI from 'dashboard/api/contacts';
import CompanyAPI from 'dashboard/api/companies';
import AgentsAPI from 'dashboard/api/agents';

const toContactOption = contact => ({
  value: contact.id,
  label: contact.email ? `${contact.name} (${contact.email})` : contact.name,
});

const toCompanyOption = company => ({
  value: company.id,
  label: company.name,
});

const toAgentOption = agent => ({
  value: agent.id,
  label: agent.name || agent.available_name || agent.email,
});

// Lazily searches the existing contacts/companies/agents APIs so the CRM forms
// can offer pickers without duplicating those resources.
export function useCrmRelationOptions() {
  const uiFlags = ref({ contact: false, company: false, assignee: false });

  // The search endpoints reject an empty query (422), so an empty picker lists
  // the first page instead.
  const searchContacts = async (query = '') => {
    const { data } = String(query || '').trim()
      ? await ContactAPI.search(query, 1, 'name')
      : await ContactAPI.get(1, 'name');
    return (data.payload || []).map(toContactOption);
  };

  const searchCompanies = async (query = '') => {
    const { data } = String(query || '').trim()
      ? await CompanyAPI.search(query, 1, 'name')
      : await CompanyAPI.get({ page: 1, sort: 'name' });
    return (data.payload || []).map(toCompanyOption);
  };

  const fetchAgents = async () => {
    const { data } = await AgentsAPI.get();
    return (data.payload || data || []).map(toAgentOption);
  };

  const loadOptions = async (kind, query = '') => {
    uiFlags.value = { ...uiFlags.value, [kind]: true };
    try {
      if (kind === 'contact') return await searchContacts(query);
      if (kind === 'company') return await searchCompanies(query);
      if (kind === 'assignee') return await fetchAgents();
      return [];
    } catch {
      // The picker is optional; a failed lookup just shows an empty list rather
      // than surfacing an unhandled rejection to the form.
      return [];
    } finally {
      uiFlags.value = { ...uiFlags.value, [kind]: false };
    }
  };

  // Creates the contact or company typed in a picker, so a first deal doesn't
  // send someone to another screen. Only the name is set; the rest of the
  // record is filled in on its own page. Errors reach the caller.
  const createOption = async (kind, name) => {
    uiFlags.value = { ...uiFlags.value, [kind]: true };
    try {
      if (kind === 'contact') {
        const { data } = await ContactAPI.create({ name });
        return toContactOption(data.payload.contact);
      }
      const { data } = await CompanyAPI.create({ company: { name } });
      return toCompanyOption(data.payload);
    } finally {
      uiFlags.value = { ...uiFlags.value, [kind]: false };
    }
  };

  return { uiFlags, loadOptions, createOption };
}
