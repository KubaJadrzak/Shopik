# frozen_string_literal: true
# typed: strict

require 'test_helper'

class ProductsControllerTest < ActionDispatch::IntegrationTest

  test 'INDEX should display the image of each product' do
    f.product(:create, title: 'Ceramic Mug', image_filename: 'ceramic-mug.jpg')

    get products_path

    assert_select 'img[alt="Ceramic Mug"][src*="products/ceramic-mug"]'
  end

  test 'INDEX should display the placeholder image for product without image' do
    f.product(:create, title: 'Mystery Box')

    get products_path

    assert_select 'img[alt="Mystery Box"][src*="default_product_image"]'
  end

end
