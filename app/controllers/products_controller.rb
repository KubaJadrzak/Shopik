# typed: strict
# frozen_string_literal: true

class ProductsController < ApplicationController
  #: -> void
  def index
    render Views::Products::Index.new(products: Product.all)
  end
end
