import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useMapGetter } from 'dashboard/composables/store';
import { usePolicy } from 'dashboard/composables/usePolicy';
import SearchAPI from 'dashboard/api/search';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import ProposalsAPI from 'dashboard/api/proposals/proposals';
import CompaniesAPI from 'dashboard/api/companies';
import PixChargesAPI from 'dashboard/api/pix/charges';
import CatalogProductsAPI from 'dashboard/api/catalog/products';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import {
  ROLES,
  CONVERSATION_PERMISSIONS,
  CONTACT_PERMISSIONS,
  PORTAL_PERMISSIONS,
} from 'dashboard/constants/permissions';
import { conversationUrl, frontendURL } from 'dashboard/helper/URLHelper';
import { fuzzyScore } from '@chatwoot/jumpbar';

const LIMIT = 6;

export function useSearchCommands() {
  const { t } = useI18n();
  const router = useRouter();
  const { checkPermissions, isFeatureFlagEnabled } = usePolicy();

  const accountId = useMapGetter('getCurrentAccountId');
  const loadedConversations = useMapGetter('getAllConversations');
  const getInbox = useMapGetter('inboxes/getInbox');

  const canSearchConversations = () =>
    checkPermissions([...ROLES, ...CONVERSATION_PERMISSIONS]);
  const canSearchContacts = () =>
    isFeatureFlagEnabled(FEATURE_FLAGS.CRM) &&
    checkPermissions([...ROLES, CONTACT_PERMISSIONS]);
  const canSearchDeals = () =>
    isFeatureFlagEnabled(FEATURE_FLAGS.CRM_PIPELINE) && checkPermissions(ROLES);
  const canSearchProposals = () =>
    isFeatureFlagEnabled(FEATURE_FLAGS.PROPOSALS) && checkPermissions(ROLES);
  const canSearchArticles = () =>
    isFeatureFlagEnabled(FEATURE_FLAGS.HELP_CENTER) &&
    checkPermissions([...ROLES, PORTAL_PERMISSIONS]);

  const conversationItem = ({ id, name, thumbnail, inboxName, snippet }) => ({
    id: `conversation-${id}`,
    title: name,
    subtitle: snippet?.replace(/\s+/g, ' ').trim(),
    badge: inboxName,
    section: t('COMMAND_BAR.SECTIONS.CONVERSATIONS'),
    avatar: { name, src: thumbnail },
    run: () =>
      router.push(
        frontendURL(conversationUrl({ accountId: accountId.value, id }))
      ),
  });

  const searchLoadedConversations = ({ text }) => {
    if (!canSearchConversations()) return [];

    return loadedConversations.value
      .map(conversation => ({
        conversation,
        score: fuzzyScore(
          text,
          `${conversation.meta.sender.name} ${conversation.id}`
        ),
      }))
      .filter(entry => entry.score > 0)
      .sort((a, b) => b.score - a.score)
      .slice(0, LIMIT)
      .map(({ conversation }) =>
        conversationItem({
          id: conversation.id,
          name: conversation.meta.sender.name,
          thumbnail: conversation.meta.sender.thumbnail,
          inboxName: getInbox.value(conversation.inbox_id)?.name,
          snippet: conversation.last_non_activity_message?.content,
        })
      );
  };

  const searchConversations = async ({ text, signal }) => {
    if (!canSearchConversations()) return [];

    const { data } = await SearchAPI.conversations({ q: text, signal });
    return data.payload.conversations.slice(0, LIMIT).map(result =>
      conversationItem({
        id: result.id,
        name: result.contact?.name,
        thumbnail: result.contact?.thumbnail,
        inboxName: result.inbox?.name,
        snippet: result.message?.content,
      })
    );
  };

  const searchContacts = async ({ text, signal }) => {
    if (!canSearchContacts()) return [];

    const { data } = await SearchAPI.contacts({ q: text, signal });
    return data.payload.contacts.slice(0, LIMIT).map(contact => ({
      id: `contact-${contact.id}`,
      title: contact.name,
      subtitle: contact.email || contact.phone_number,
      section: t('COMMAND_BAR.SECTIONS.CONTACTS'),
      avatar: { name: contact.name, src: contact.thumbnail },
      run: () =>
        router.push(
          frontendURL(`accounts/${accountId.value}/contacts/${contact.id}`)
        ),
    }));
  };

  const searchDeals = async ({ text, signal }) => {
    if (!canSearchDeals()) return [];

    const { data } = await CrmDealsAPI.get({ q: text }, { signal });
    return (data.payload || []).slice(0, LIMIT).map(deal => ({
      id: `deal-${deal.id}`,
      title: deal.name,
      subtitle: [deal.contact?.name, deal.pipeline_stage?.name]
        .filter(Boolean)
        .join(' · '),
      badge: formatDealValue(deal.value, deal.currency),
      section: t('COMMAND_BAR.SECTIONS.DEALS'),
      icon: 'i-lucide-handshake',
      run: () =>
        router.push(
          frontendURL(`accounts/${accountId.value}/crm/deals/${deal.id}`)
        ),
    }));
  };

  const searchProposals = async ({ text, signal }) => {
    if (!canSearchProposals()) return [];

    const { data } = await ProposalsAPI.get({ q: text }, { signal });
    return (data.payload || []).slice(0, LIMIT).map(proposal => ({
      id: `proposal-${proposal.id}`,
      title: [proposal.number, proposal.title].filter(Boolean).join(' · '),
      subtitle: proposal.contact?.name,
      badge: formatDealValue(proposal.total, proposal.currency),
      section: t('COMMAND_BAR.SECTIONS.PROPOSALS'),
      icon: 'i-lucide-file-text',
      run: () =>
        router.push(
          frontendURL(`accounts/${accountId.value}/proposals/${proposal.id}`)
        ),
    }));
  };

  const searchCompanies = async ({ text, signal }) => {
    if (
      !isFeatureFlagEnabled(FEATURE_FLAGS.COMPANIES) ||
      !checkPermissions(ROLES)
    )
      return [];

    const id = accountId.value;
    const { data } = await CompaniesAPI.search(text, 1, 'name', { signal });
    return data.payload.slice(0, LIMIT).map(company => ({
      id: `company-${company.id}`,
      title: company.name,
      subtitle: company.domain,
      section: t('SIDEBAR.COMPANIES'),
      icon: 'i-lucide-building-2',
      run: () =>
        router.push(frontendURL(`accounts/${id}/companies/${company.id}`)),
    }));
  };

  const searchPixCharges = async ({ text, signal }) => {
    if (!isFeatureFlagEnabled(FEATURE_FLAGS.PIX) || !checkPermissions(ROLES))
      return [];

    const id = accountId.value;
    const { data } = await PixChargesAPI.get({ q: text }, { signal });
    return data.payload.slice(0, LIMIT).map(charge => ({
      id: `pix-${charge.id}`,
      title: charge.description || `${t('PIX.DETAIL.TITLE')} #${charge.id}`,
      subtitle: charge.contact?.name,
      badge: formatDealValue(charge.amount, 'BRL'),
      section: t('PIX.NAV.TITLE'),
      icon: 'i-lucide-qr-code',
      run: () => router.push(frontendURL(`accounts/${id}/pix/${charge.id}`)),
    }));
  };

  const searchProducts = async ({ text, signal }) => {
    if (
      !isFeatureFlagEnabled(FEATURE_FLAGS.CATALOG) ||
      !checkPermissions(ROLES)
    )
      return [];

    const id = accountId.value;
    const { data } = await CatalogProductsAPI.get(
      { q: text, limit: LIMIT },
      { signal }
    );
    return data.payload.map(product => ({
      id: `product-${product.id}`,
      title: product.name,
      subtitle: product.sku,
      section: t('CATALOG.NAV.PRODUCTS'),
      icon: 'i-lucide-package',
      run: () =>
        router.push(
          frontendURL(`accounts/${id}/catalog/products/${product.id}`)
        ),
    }));
  };

  const searchArticles = async ({ text, signal }) => {
    if (!canSearchArticles()) return [];

    const { data } = await SearchAPI.articles({ q: text, signal });
    return data.payload.articles.slice(0, LIMIT).map(article => ({
      id: `article-${article.id}`,
      title: article.title,
      subtitle: article.category_name,
      section: t('COMMAND_BAR.SECTIONS.ARTICLES'),
      icon: 'i-lucide-file-text',
      run: () =>
        router.push(
          frontendURL(
            `accounts/${accountId.value}/portals/${article.portal_slug}/${article.locale}/articles/edit/${article.id}`
          )
        ),
    }));
  };

  const searchEverything = ({ text }) => {
    if (
      !canSearchConversations() &&
      !canSearchContacts() &&
      !canSearchArticles()
    ) {
      return [];
    }

    return [
      {
        id: 'search_everything',
        title: t('COMMAND_BAR.COMMANDS.SEE_ALL_RESULTS', { query: text }),
        icon: 'i-lucide-search',
        run: () => router.push({ name: 'search', query: { q: text } }),
      },
    ];
  };

  return {
    searchLoadedConversations,
    searchConversations,
    searchContacts,
    searchDeals,
    searchProposals,
    searchCompanies,
    searchPixCharges,
    searchProducts,
    searchArticles,
    searchEverything,
  };
}
