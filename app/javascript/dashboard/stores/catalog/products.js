import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CatalogProductsAPI from 'dashboard/api/catalog/products';
import CatalogProductVariantsAPI from 'dashboard/api/catalog/productVariants';
import {
  buildProductCreateParams,
  buildProductUpdateParams,
  buildVariantParams,
} from 'dashboard/helper/catalog/productPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeProduct = data => camelcaseKeys(data || {}, { deep: true });

const buildQueryParams = (filters = {}) => {
  const params = {};
  if (filters.search) params.q = filters.search;
  if (filters.catalogCategoryId)
    params.catalog_category_id = filters.catalogCategoryId;
  if (filters.catalogSupplierId)
    params.catalog_supplier_id = filters.catalogSupplierId;
  if (filters.productType) params.product_type = filters.productType;
  if (filters.active === true || filters.active === false) {
    params.active = filters.active;
  }
  return params;
};

export const useCatalogProductsStore = defineStore('catalogProducts', {
  state: () => ({
    records: [],
    activeProductId: null,
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      savingVariant: false,
      deletingVariant: false,
    },
  }),

  getters: {
    getProducts: state => state.records,
    getProductById: state => id =>
      state.records.find(product => product.id === Number(id)) || null,
    getActiveProduct() {
      return (
        this.records.find(product => product.id === this.activeProductId) ||
        null
      );
    },
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    setActiveProductId(id) {
      this.activeProductId = id ? Number(id) : null;
    },

    upsertProduct(product) {
      const index = this.records.findIndex(record => record.id === product.id);
      if (index === -1) this.records.push(product);
      else this.records[index] = product;
    },

    async get(filters = {}, { silent = false, signal } = {}) {
      if (!silent) this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CatalogProductsAPI.get(
          buildQueryParams(filters),
          { signal }
        );
        signal?.throwIfAborted();
        this.records = camelizeProduct(data.payload || []);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        if (!silent) this.setUIFlag({ fetchingList: false });
      }
    },

    async show(id) {
      this.setUIFlag({ fetchingItem: true });
      try {
        const { data } = await CatalogProductsAPI.show(id);
        const product = camelizeProduct(data.payload);
        this.upsertProduct(product);
        this.setActiveProductId(id);
        return product;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingItem: false });
      }
    },

    async create(form) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await CatalogProductsAPI.create(
          buildProductCreateParams(form)
        );
        const product = camelizeProduct(data.payload);
        this.upsertProduct(product);
        return product;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update({ id, ...form }) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await CatalogProductsAPI.update(
          id,
          buildProductUpdateParams(form)
        );
        const product = camelizeProduct(data.payload);
        this.upsertProduct(product);
        return product;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await CatalogProductsAPI.delete(id);
        this.records = this.records.filter(record => record.id !== Number(id));
        if (this.activeProductId === Number(id)) this.setActiveProductId(null);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },

    // Variants are managed through the nested API; refreshing the product keeps
    // the detail page in sync with the server's computed stock.
    async createVariant(productId, form) {
      this.setUIFlag({ savingVariant: true });
      try {
        await CatalogProductVariantsAPI.create(
          productId,
          buildVariantParams(form)
        );
        return await this.show(productId);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ savingVariant: false });
      }
    },

    async updateVariant(productId, id, form) {
      this.setUIFlag({ savingVariant: true });
      try {
        await CatalogProductVariantsAPI.update(
          productId,
          id,
          buildVariantParams(form)
        );
        return await this.show(productId);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ savingVariant: false });
      }
    },

    async deleteVariant(productId, id) {
      this.setUIFlag({ deletingVariant: true });
      try {
        await CatalogProductVariantsAPI.delete(productId, id);
        return await this.show(productId);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingVariant: false });
      }
    },
  },
});
