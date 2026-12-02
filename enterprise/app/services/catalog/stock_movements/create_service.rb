class Catalog::StockMovements::CreateService
  pattr_initialize [:account!, :params!, { user: nil }]

  MOVEMENT_ATTRIBUTES = %i[
    catalog_product_id catalog_product_variant_id movement_type quantity unit_cost reason reference occurred_at
  ].freeze

  def perform
    movement = account.catalog_stock_movements.new(attributes)

    # Lock the product row so concurrent movements serialize: the stock read in
    # `enough_stock_available` and `apply_stock_change!` must not be lost.
    movement.catalog_product.with_lock do
      movement.save!
      apply_stock_change!(movement)
    end

    movement
  end

  private

  def attributes
    params.to_h.symbolize_keys.slice(*MOVEMENT_ATTRIBUTES).merge(user: user)
  end

  # The balance lives on the variant when one is given, otherwise on the product
  # itself. Adjustment sets the absolute quantity; entry and exit apply a delta.
  def apply_stock_change!(movement)
    target = movement.catalog_product_variant || movement.catalog_product
    target.update!(stock_quantity: resulting_quantity(movement, target))
  end

  def resulting_quantity(movement, target)
    case movement.movement_type
    when 'entry' then target.stock_quantity + movement.quantity
    when 'exit' then target.stock_quantity - movement.quantity
    else movement.quantity
    end
  end
end
