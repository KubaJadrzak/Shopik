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
  title:            'Washed Linen Duvet Cover',
  description:      'A duvet cover in 100% washed linen with a soft, lived-in feel and a concealed button fastening. Double size.',
  price:            89.99,
  membership_price: 71.99,
  image_filename:   'washed-linen-duvet-cover.jpg',
)

Product.create!(
  title:            'Ring Ceramic Vase',
  description:      'A sculptural ring-shaped vase in matte, sand-coloured ceramic. Ideal for a single dried stem. Height 24 cm.',
  price:            35.99,
  membership_price: 28.79,
  image_filename:   'ring-ceramic-vase.jpg',
)

Product.create!(
  title:            'Cone Shade Table Lamp',
  description:      'A table lamp with a cone-shaped cotton shade on a fluted black metal base. Height 40 cm.',
  price:            69.99,
  membership_price: 55.99,
  image_filename:   'cone-shade-table-lamp.jpg',
)

Product.create!(
  title:            'Washed Linen Cushion Cover',
  description:      'A square cushion cover in washed linen with a hidden zip. 50 x 50 cm. Filling not included.',
  price:            25.99,
  membership_price: 20.79,
  image_filename:   'washed-linen-cushion-cover.jpg',
)

Product.create!(
  title:            'Amber Wood Reed Diffuser',
  description:      'A reed diffuser in tinted glass with a wooden collar and natural rattan reeds. Notes of amber and cedarwood. 200 ml.',
  price:            29.99,
  membership_price: 23.99,
  image_filename:   'amber-wood-reed-diffuser.jpg',
)

Product.create!(
  title:            'Stoneware Dinner Plate',
  description:      'A matte stoneware plate with a raised rim and a soft cream glaze. Ø 27 cm. Dishwasher safe.',
  price:            9.99,
  membership_price: 7.99,
  image_filename:   'stoneware-dinner-plate.jpg',
)

Product.create!(
  title:            'Chunky Knit Throw',
  description:      'A generous throw in a chunky ecru knit, made to drape over a chair or the end of the bed. 130 x 170 cm.',
  price:            59.99,
  membership_price: 47.99,
  image_filename:   'chunky-knit-throw.jpg',
)

Product.create!(
  title:            'Stone-Effect Scented Candle',
  description:      'A scented candle in a stone-effect ceramic holder, with notes of white flowers and cotton. 200 g.',
  price:            22.99,
  membership_price: 18.39,
  image_filename:   'stone-effect-scented-candle.jpg',
)

Product.create!(
  title:            'Textured Clay Vase',
  description:      'A hand-shaped vase in raw-finish clay with an organic silhouette. Each piece is unique. Height 20 cm.',
  price:            39.99,
  membership_price: 31.99,
  image_filename:   'textured-clay-vase.jpg',
)

Product.create!(
  title:            'Ribbed Glass Tumbler',
  description:      'A tumbler in clear glass with a fine ribbed pattern that catches the light. 300 ml.',
  price:            6.99,
  membership_price: 5.59,
  image_filename:   'ribbed-glass-tumbler.jpg',
)

Product.create!(
  title:            'Linen Napkins (Set of 4)',
  description:      'Four washed linen napkins in soft, sun-faded tones, with a stitched hem. 45 x 45 cm each.',
  price:            19.99,
  membership_price: 15.99,
  image_filename:   'linen-napkins.jpg',
)

Product.create!(
  title:            'Cotton Terry Towel',
  description:      'A soft, absorbent bath towel in 600 g/m² cotton terry, with a hanging loop. 70 x 140 cm.',
  price:            19.99,
  membership_price: 15.99,
  image_filename:   'cotton-terry-towel.jpg',
)
