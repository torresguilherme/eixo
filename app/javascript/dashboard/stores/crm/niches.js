import { defineStore } from 'pinia';
import CrmNichesAPI from 'dashboard/api/crm/niches';

// Catálogo de nichos de CRM (config/niches.yml). O backend devolve os textos já
// localizados no idioma da conta, então a store só guarda a lista e a escolha
// atual. Usada no onboarding (seleção inicial) e nas configurações do CRM.
export const useCrmNichesStore = defineStore('crmNiches', {
  state: () => ({
    records: [],
    currentNiche: null,
    uiFlags: {
      fetchingList: false,
      applying: false,
    },
  }),

  getters: {
    getNiches: state => state.records,
    getCurrentNiche: state => state.currentNiche,
    getCurrentNicheRecord() {
      return (
        this.records.find(niche => niche.key === this.currentNiche) || null
      );
    },
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    async get() {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CrmNichesAPI.get();
        this.records = data.payload || [];
        this.currentNiche = data.meta?.current_niche || null;
        return this.records;
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    async ensureLoaded() {
      if (this.records.length) return this.records;
      return this.get();
    },

    async apply(key) {
      this.setUIFlag({ applying: true });
      try {
        const { data } = await CrmNichesAPI.apply(key);
        this.currentNiche = data.payload?.key || key;
        return data.payload;
      } finally {
        this.setUIFlag({ applying: false });
      }
    },
  },
});
