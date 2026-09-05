class CreateCompilations < ActiveRecord::Migration[8.1]
  def change
    create_table :compilations do |t|
      t.references :user, null: false, foreign_key: true
      t.references :api_key, null: true, foreign_key: true
      t.boolean :ok, null: false
      t.integer :source_length, null: false
      t.string :kind, null: false, default: 'api' # api | showcase
      t.string :ip

      t.timestamps
    end

    add_index :compilations, :created_at
  end
end
