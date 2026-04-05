class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :booking,          null: false, foreign_key: true
      t.string     :payment_provider, null: false
      t.string     :provider_transaction_id, null: false
      t.decimal    :amount,           null: false, precision: 8, scale: 2
      t.string     :currency,         null: false, default: 'GBP'
      t.string     :status,           null: false, default: 'authorised'
      t.string     :card_last_four
      t.datetime   :authorised_at,    null: false
      t.datetime   :captured_at

      t.timestamps
    end

    add_index :payments, :provider_transaction_id, unique: true
    add_index :payments, :status
    #add_index :payments, :booking_id
  end
end
