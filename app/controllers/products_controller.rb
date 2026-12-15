# frozen_string_literal: true
# typed: true

class ProductsController < ApplicationController

  def index
    render Views::Products::Index.new(products: Product.all)
  end
end
