use ecommerce_db


--roles

INSERT INTO roles (role_name,description)VALUES('admin',    'Full system access'),
('customer', 'Regular shopper'),
('vendor',   'Manages own product listings');

--USERS

INSERT INTO  users (first_name, last_name, email, phone, password_hash, email_verified_at)VALUES('Asha',  'Kapoor',  'asha.kapoor@example.com',  '+919810000001', '$2y$10$placeholderHashAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA', NOW()),
('Rohan', 'Mehta',   'rohan.mehta@example.com',  '+919810000002', '$2y$10$placeholderHashBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB', NOW()),
('Priya', 'Nair',    'priya.nair@example.com',   '+919810000003', '$2y$10$placeholderHashCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC', NULL);


INSERT INTO user_roles  (user_id, role_id) VALUES
(1, 1), (1, 2),   -- Asha: admin + customer
(2, 2),           -- Rohan: customer
(3, 2);           -- Priya: customer

-- Addresses
INSERT INTO addresses (user_id, address_type, line1, city, state, postal_code, country, is_default) VALUES
(1, 'billing',  '12 MG Road',        'Bengaluru', 'Karnataka',   '560001', 'India', TRUE),
(1, 'shipping', '12 MG Road',        'Bengaluru', 'Karnataka',   '560001', 'India', TRUE),
(2, 'billing',  '45 Marine Drive',   'Mumbai',    'Maharashtra', '400002', 'India', TRUE),
(2, 'shipping', '45 Marine Drive',   'Mumbai',    'Maharashtra', '400002', 'India', TRUE);

-- Categories
INSERT INTO categories (parent_category_id, name, slug, description) VALUES
(NULL, 'Electronics', 'electronics', 'Devices and gadgets'),
(NULL, 'Apparel',     'apparel',     'Clothing and accessories');

INSERT INTO categories (parent_category_id, name, slug, description) VALUES
(1, 'Smartphones', 'smartphones', 'Mobile phones'),
(2, 'Footwear',    'footwear',    'Shoes and sandals');

-- Brands
INSERT INTO brands (name, slug, website) VALUES
('Nimbus',  'nimbus',  'https://nimbus.example.com'),
('Stridex', 'stridex', 'https://stridex.example.com');

-- Products
INSERT INTO products (sku, name, slug, description, brand_id, category_id, base_price) VALUES
('NIM-PH-001', 'Nimbus Aero Phone',  'nimbus-aero-phone',  'Lightweight 5G smartphone with a 6.5-inch display.', 1, 3, 24999.00),
('STX-SH-001', 'Stridex Runner Shoe','stridex-runner-shoe','Breathable running shoe for daily training.',        2, 4, 3499.00);

-- Product images
INSERT INTO product_images (product_id, image_url, alt_text, sort_order, is_primary) VALUES
(1, 'https://cdn.example.com/products/nimbus-aero-1.jpg', 'Nimbus Aero Phone front view', 1, TRUE),
(2, 'https://cdn.example.com/products/stridex-runner-1.jpg', 'Stridex Runner Shoe side view', 1, TRUE);

-- Attributes & values
INSERT INTO attributes (name) VALUES ('Color'), ('Size');

INSERT INTO attribute_values (attribute_id, value) VALUES
(1, 'Midnight Black'), (1, 'Pearl White'),
(2, 'UK 8'), (2, 'UK 9');

-- Variants
INSERT INTO product_variants (product_id, sku, price, weight_grams) VALUES
(1, 'NIM-PH-001-BLK', 24999.00, 180),
(1, 'NIM-PH-001-WHT', 24999.00, 180),
(2, 'STX-SH-001-UK8', 3499.00, 320),
(2, 'STX-SH-001-UK9', 3499.00, 330);

INSERT INTO variant_attribute_values (variant_id, value_id) VALUES
(1, 1), -- Phone Black
(2, 2), -- Phone White
(3, 3), -- Shoe UK8
(4, 4); -- Shoe UK9

-- Inventory
INSERT INTO inventory (variant_id, quantity_on_hand, quantity_reserved, reorder_level, warehouse_location) VALUES
(1, 50, 0, 10, 'BLR-WH-1'),
(2, 30, 0, 10, 'BLR-WH-1'),
(3, 100, 0, 20, 'BOM-WH-1'),
(4, 80, 0, 20, 'BOM-WH-1');

-- Shipping methods
INSERT INTO shipping_methods (name, carrier, base_cost, estimated_days) VALUES
('Standard', 'BlueDart', 49.00, 5),
('Express',  'BlueDart', 149.00, 2);

-- Payment methods
INSERT INTO payment_methods (user_id, type, provider, account_last4, is_default) VALUES
(2, 'card', 'Visa', '4242', TRUE);

-- Cart + cart items (Rohan currently shopping)
INSERT INTO cart (user_id, status) VALUES (2, 'active');
INSERT INTO cart_item (cart_id, variant_id, quantity, unite_price) VALUES
(1, 3, 1, 3499.00);

-- A completed order for Rohan
INSERT INTO orders
(order_no, user_id, billing_address_id, shipping_address_id, shipping_method_id,
 status, sub_total, tax_amount, shipping_cost, discount, total_amount)
VALUES
('ORD-2026-0001', 2, 3, 4, 1, 'confirmed', 3499.00, 175.00, 49.00, 0.00, 3723.00);

INSERT INTO order_items (order_id, variant_id, product_name_snapshot, sku_snapshot, quantity, unit_price, line_total) VALUES
(1, 3, 'Stridex Runner Shoe', 'STX-SH-001-UK8', 1, 3499.00, 3499.00);

INSERT INTO payments (order_id, payment_method_id, amount, currency, status, transaction_ref, paid_at) VALUES
(1, 1, 3723.00, 'INR', 'captured', 'TXN-REF-0001', NOW());

-- Coupon
INSERT INTO coupons (code, description, discount_type, discount_value, min_order_amount, max_uses, valid_from, valid_until) VALUES
('WELCOME10', '10% off first order', 'percentage', 10.00, 500.00, 1000, '2026-01-01', '2026-12-31');

-- Review
INSERT INTO reviews (product_id, user_id, order_item_id, rating, title, comment, is_approved) VALUES
(2, 2, 1, 5, 'Great fit', 'Comfortable for long runs and true to size.', TRUE);

-- Wishlist
INSERT INTO wishlists (user_id, name) VALUES (3, 'Priya''s Wishlist');
INSERT INTO wishlist_items (wishlist_id, product_id) VALUES (1, 1);

