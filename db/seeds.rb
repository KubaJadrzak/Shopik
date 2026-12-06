# frozen_string_literal: true

# Resets the application to a demo state: removes all existing records, then creates example users and products.
# Load with bin/rails db:seed, or use bin/reset to rebuild the database from scratch first.

User.destroy_all
Product.destroy_all
Cart.destroy_all
CartItem.destroy_all
Order.destroy_all
OrderItem.destroy_all
Subscription.destroy_all
Payment.destroy_all


3.times do |i|
  User.create!(
    email:                 "user#{i + 1}@example.com",
    password:              'password',
    password_confirmation: 'password',
    username:              "user#{i + 1}",
  )
end

Product.create!(
  title:            'Classic Cotton T-Shirt',
  description:      'A soft, midweight crew neck made from 100% organic cotton. Cut for a relaxed everyday fit.',
  price:            19.99,
  membership_price: 15.99,
  image_filename:   'classic-cotton-t-shirt.jpg',
)

Product.create!(
  title:            'Pullover Hoodie',
  description:      'A warm fleece-lined hoodie with a kangaroo pocket and an adjustable drawstring hood.',
  price:            44.99,
  membership_price: 35.99,
  image_filename:   'pullover-hoodie.jpg',
)

Product.create!(
  title:            'Wool Beanie',
  description:      'A ribbed knit beanie in a warm wool blend, with a fold-over cuff. One size fits most.',
  price:            18.00,
  membership_price: 14.40,
  image_filename:   'wool-beanie.jpg',
)

Product.create!(
  title:            'Everyday Socks (3-Pack)',
  description:      'Three pairs of breathable cotton-blend socks with cushioned soles and reinforced heels.',
  price:            11.99,
  membership_price: 9.59,
  image_filename:   'everyday-socks.jpg',
)

Product.create!(
  title:            'Canvas Tote Bag',
  description:      'A sturdy, roomy tote with reinforced handles and an inner pocket. Fits a laptop or a grocery run.',
  price:            16.99,
  membership_price: 13.59,
  image_filename:   'canvas-tote-bag.jpg',
)

Product.create!(
  title:            'Leather Keychain',
  description:      'A full-grain leather loop with a solid metal ring that develops character with use.',
  price:            9.99,
  membership_price: 7.99,
  image_filename:   'leather-keychain.jpg',
)

Product.create!(
  title:            'Ceramic Mug',
  description:      'A 350 ml glazed stoneware mug with a comfortable handle. Dishwasher and microwave safe.',
  price:            12.50,
  membership_price: 9.99,
  image_filename:   'ceramic-mug.jpg',
)

Product.create!(
  title:            'Insulated Water Bottle',
  description:      'A 750 ml double-walled stainless steel bottle that keeps drinks cold or hot for hours.',
  price:            24.99,
  membership_price: 19.99,
  image_filename:   'insulated-water-bottle.jpg',
)

Product.create!(
  title:            'Hardcover Notebook',
  description:      'An A5 notebook with 192 dotted pages, a lay-flat binding, a ribbon marker and an elastic closure.',
  price:            13.99,
  membership_price: 11.19,
  image_filename:   'hardcover-notebook.jpg',
)

Product.create!(
  title:            'Scented Soy Candle',
  description:      'A hand-poured soy wax candle with notes of cedar and vanilla, in a reusable glass jar.',
  price:            17.50,
  membership_price: 14.00,
  image_filename:   'scented-soy-candle.jpg',
)
