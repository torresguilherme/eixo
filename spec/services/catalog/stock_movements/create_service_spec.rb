require 'rails_helper'
require 'timeout'

# These examples run outside the transactional rollback on purpose: the
# concurrent writers need their own committed connections to actually race
# instead of sharing one test transaction. Rows are cleaned up explicitly with
# class-level deletes, because `association.delete_all` nullifies a dependent
# foreign key instead of removing the rows.
RSpec.describe Catalog::StockMovements::CreateService do
  self.use_transactional_tests = false

  let(:account) { create(:account) }
  let!(:product) { create(:catalog_product, account: account, stock_quantity: 10) }

  after do
    CatalogStockMovement.where(account_id: account.id).delete_all
    CatalogProductVariant.where(account_id: account.id).delete_all
    CatalogProduct.where(account_id: account.id).delete_all
    Audited::Audit.where(associated: account).delete_all
    account.destroy!
  end

  def register_exit(quantity, variant: nil)
    ActiveRecord::Base.connection_pool.with_connection do
      described_class.new(
        account: account,
        params: {
          catalog_product_id: product.id,
          catalog_product_variant_id: variant&.id,
          movement_type: 'exit',
          quantity: quantity
        }
      ).perform
    end
  end

  # Fires `count` writers that all start at the same instant, and returns the
  # number that committed along with the errors the losers raised.
  def race_exits(count, quantity, variant: nil)
    barrier = Concurrent::CyclicBarrier.new(count)
    successes = Concurrent::Array.new
    failures = Concurrent::Array.new

    threads = Array.new(count) do
      Thread.new do
        barrier.wait
        register_exit(quantity, variant: variant)
        successes << true
      rescue StandardError => e
        failures << e
      end
    end
    threads.each { |thread| thread.join(15) }

    [successes, failures, threads]
  end

  it 'never oversells under load when many exits race on the same product' do
    successes, failures, threads = race_exits(20, 1)

    expect(threads).to all(satisfy { |thread| !thread.alive? })
    expect(failures.map { |error| error.class.name }).to all(eq('ActiveRecord::RecordInvalid'))
    expect(successes.size).to eq(10)
    expect(CatalogStockMovement.where(account_id: account.id).count).to eq(10)
    expect(product.reload.stock_quantity).to eq(0)
  end

  it 'never oversells when exits race on the same variant' do
    variant = create(:catalog_product_variant, catalog_product: product, stock_quantity: 10)

    successes, failures, = race_exits(6, 4, variant: variant)

    expect(failures.map { |error| error.class.name }).to all(eq('ActiveRecord::RecordInvalid'))
    expect(successes.size).to eq(2)
    expect(variant.reload.stock_quantity).to eq(2)
  end
end
