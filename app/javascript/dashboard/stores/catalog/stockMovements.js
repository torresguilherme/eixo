import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CatalogStockMovementsAPI from 'dashboard/api/catalog/stockMovements';
import { buildStockMovementParams } from 'dashboard/helper/catalog/productPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeMovement = data => camelcaseKeys(data || {}, { deep: true });

export const useCatalogStockMovementsStore = defineStore(
  'catalogStockMovements',
  {
    state: () => ({
      records: [],
      activeProductId: null,
      uiFlags: {
        fetchingList: false,
        creatingItem: false,
      },
    }),

    getters: {
      getMovements: state => state.records,
      getUIFlags: state => state.uiFlags,
    },

    actions: {
      setUIFlag(flags) {
        this.uiFlags = { ...this.uiFlags, ...flags };
      },

      async get(productId, { silent = false } = {}) {
        if (productId !== this.activeProductId) this.records = [];
        this.activeProductId = productId ? Number(productId) : null;
        if (!silent) this.setUIFlag({ fetchingList: true });
        try {
          const { data } = await CatalogStockMovementsAPI.get(productId);
          this.records = camelizeMovement(data.payload || []);
          return this.records;
        } catch (error) {
          return throwErrorMessage(error);
        } finally {
          if (!silent) this.setUIFlag({ fetchingList: false });
        }
      },

      async create(productId, form) {
        this.setUIFlag({ creatingItem: true });
        try {
          const { data } = await CatalogStockMovementsAPI.create(
            productId,
            buildStockMovementParams(form)
          );
          const movement = camelizeMovement(data.payload);
          this.records = [movement, ...this.records];
          return movement;
        } catch (error) {
          return throwErrorMessage(error);
        } finally {
          this.setUIFlag({ creatingItem: false });
        }
      },
    },
  }
);
