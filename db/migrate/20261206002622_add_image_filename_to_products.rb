# frozen_string_literal: true

class AddImageFilenameToProducts < ActiveRecord::Migration[8.1]
  def change
    add_column :products, :image_filename, :string
  end
end
