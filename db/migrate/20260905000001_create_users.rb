class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email, null: false
      t.string :password_digest, null: false
      t.string :name
      t.string :stripe_customer_id
      t.string :plan, null: false, default: 'free'
      t.string :stripe_subscription_id
      t.string :subscription_status, default: 'active'
      t.integer :compilations_count, null: false, default: 0
      t.integer :period_compilations_count, null: false, default: 0
      t.datetime :period_reset_at

      t.timestamps
    end

    add_index :users, :email, unique: true
    add_index :users, :stripe_customer_id, unique: true
  end
end
