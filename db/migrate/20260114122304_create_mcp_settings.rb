class CreateMcpSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :mcp_settings do |t|
      t.string :key, null: false
      t.text :value
      t.string :description

      t.timestamps
    end

    add_index :mcp_settings, :key, unique: true
  end
end
