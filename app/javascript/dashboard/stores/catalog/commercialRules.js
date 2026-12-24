import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CommercialRulesAPI from 'dashboard/api/catalog/commercialRules';

// The terms keep the names of the API: the form edits them and sends them back as they are.
const camelizeRule = rule => ({
  ...camelcaseKeys(rule, { deep: true }),
  terms: rule.terms || {},
  source: rule.source || {},
});

// Only sentences written for people reach the screen; `errors` says which fields to look at.
const asFormError = error => {
  const data = error.response?.data || {};
  return Object.assign(new Error(data.message || ''), {
    errors: data.errors || [],
    stale: error.response?.status === 409,
  });
};

export const useCommercialRulesStore = defineStore('commercialRules', {
  state: () => ({ records: [], saving: false }),

  getters: {
    byStatus: state => statuses =>
      state.records.filter(rule => statuses.includes(rule.status)),
  },

  actions: {
    keep(rule) {
      const index = this.records.findIndex(record => record.id === rule.id);
      if (index === -1) this.records.unshift(rule);
      else this.records[index] = rule;
      return rule;
    },

    async get() {
      try {
        const { data } = await CommercialRulesAPI.get();
        this.records = data.payload.map(camelizeRule);
      } catch (error) {
        throw asFormError(error);
      }
    },

    async show(id) {
      const { data } = await CommercialRulesAPI.show(id);
      return this.keep(camelizeRule(data.payload));
    },

    async change(request) {
      this.saving = true;
      try {
        const { data } = await request();
        return data.payload ? this.keep(camelizeRule(data.payload)) : data;
      } catch (error) {
        throw asFormError(error);
      } finally {
        this.saving = false;
      }
    },

    // fromRuleId: another condition written from the same passage.
    save({ id, lockVersion, fromRuleId, ...content }) {
      return this.change(() =>
        id
          ? CommercialRulesAPI.update(id, {
              ...content,
              lock_version: lockVersion,
            })
          : CommercialRulesAPI.create({ ...content, from_rule_id: fromRuleId })
      );
    },

    confirm(rule) {
      return this.change(() =>
        CommercialRulesAPI.confirm(rule.id, rule.lockVersion)
      );
    },

    disable(rule) {
      return this.change(() =>
        CommercialRulesAPI.disable(rule.id, rule.lockVersion)
      );
    },

    reject(rule, reason) {
      return this.change(() =>
        CommercialRulesAPI.reject(rule.id, rule.lockVersion, reason)
      );
    },

    // Looks for conditions in the texts of the agents and in the documents.
    scan() {
      return this.change(() => CommercialRulesAPI.scan());
    },

    async publish(rules) {
      await this.change(() =>
        CommercialRulesAPI.publish(
          rules.map(rule => ({ id: rule.id, lock_version: rule.lockVersion }))
        )
      );
      return this.get();
    },
  },
});
