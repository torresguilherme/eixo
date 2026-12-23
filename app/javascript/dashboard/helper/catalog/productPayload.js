import { toMoneyParam } from 'dashboard/helper/money';
import { PRODUCT_TYPES } from 'dashboard/helper/catalog/constants';

const toNullableNumber = value => {
  if (value === '' || value === null || value === undefined) return null;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? null : parsed;
};

const toNullableString = value => {
  if (value === null || value === undefined) return null;
  const trimmed = String(value).trim();
  return trimmed === '' ? null : trimmed;
};

// Relations arrive as '' from the unselected Select, so normalize to null.
const toNullableId = value => {
  if (value === '' || value === null || value === undefined) return null;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? null : parsed;
};

const baseProductFields = form => ({
  name: form.name,
  sku: toNullableString(form.sku),
  description: toNullableString(form.description),
  product_type: form.productType || PRODUCT_TYPES.PRODUCT,
  unit: toNullableString(form.unit),
  price: toMoneyParam(form.price),
  cost: toMoneyParam(form.cost),
  track_inventory: Boolean(form.trackInventory),
  stock_quantity: toNullableNumber(form.stockQuantity) ?? 0,
  minimum_stock: toNullableNumber(form.minimumStock) ?? 0,
  active: form.active === undefined ? true : Boolean(form.active),
  catalog_category_id: toNullableId(form.catalogCategoryId),
  catalog_supplier_id: toNullableId(form.catalogSupplierId),
});

// Create and update accept the same writable columns on the products resource.
export const buildProductCreateParams = form => ({
  catalog_product: baseProductFields(form),
});

export const buildProductUpdateParams = form => ({
  catalog_product: baseProductFields(form),
});

export const buildVariantParams = form => ({
  catalog_product_variant: {
    name: form.name,
    sku: toNullableString(form.sku),
    price: toMoneyParam(form.price),
    cost: toMoneyParam(form.cost),
    stock_quantity: toNullableNumber(form.stockQuantity) ?? 0,
    position: toNullableNumber(form.position) ?? 0,
    active: form.active === undefined ? true : Boolean(form.active),
  },
});

export const buildStockMovementParams = form => ({
  catalog_stock_movement: {
    catalog_product_variant_id: toNullableId(form.catalogProductVariantId),
    movement_type: form.movementType,
    quantity: toNullableNumber(form.quantity) ?? 0,
    unit_cost: toMoneyParam(form.unitCost),
    reason: toNullableString(form.reason),
    reference: toNullableString(form.reference),
  },
});

export const buildCategoryParams = form => ({
  catalog_category: {
    name: form.name,
    description: toNullableString(form.description),
    position: toNullableNumber(form.position) ?? 0,
    active: form.active === undefined ? true : Boolean(form.active),
  },
});

export const buildSupplierParams = form => ({
  catalog_supplier: {
    name: form.name,
    document: toNullableString(form.document),
    email: toNullableString(form.email),
    phone: toNullableString(form.phone),
    notes: toNullableString(form.notes),
    active: form.active === undefined ? true : Boolean(form.active),
  },
});
