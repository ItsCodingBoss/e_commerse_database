SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
 
DROP DATABASE IF EXISTS ecommerce_db;
CREATE DATABASE ecommerce_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE ecommerce_db;
 

CREATE TABLE roles (

role_id      TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
role_name    VARCHAR(50)  NOT NULL,
description  VARCHAR(255) NULL,

CONSTRAINT uq_roles_role_name UNIQUE (role_name)
) ENGINE=InnoDB COMMENT='System roles used for RBAC (admin, customer, vendor, support...)';
 
CREATE TABLE users (

user_id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
uuid               CHAR(36)     NOT NULL,
first_name         VARCHAR(60)  NOT NULL,
last_name          VARCHAR(60)  NOT NULL,
email              VARCHAR(150) NOT NULL,
phone              VARCHAR(20)  NULL,
password_hash      VARCHAR(255) NOT NULL,
is_active          BOOLEAN      NOT NULL DEFAULT TRUE,
email_verified_at  DATETIME     NULL,
created_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
updated_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

CONSTRAINT uq_users_uuid  UNIQUE (uuid),
CONSTRAINT uq_users_email UNIQUE (email)
)ENGINE=InnoDB COMMENT='Application end users (customers, vendors, staff)';
 
CREATE INDEX idx_users_active ON users (is_active);
 
CREATE TABLE user_roles (

user_id  BIGINT UNSIGNED   NOT NULL,
role_id  TINYINT UNSIGNED  NOT NULL,
granted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

PRIMARY KEY (user_id, role_id),
CONSTRAINT fk_user_roles_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_user_roles_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Many-to-many: which roles each user holds';
 
CREATE TABLE addresses (

address_id    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
user_id       BIGINT UNSIGNED NOT NULL,
address_type  ENUM('billing','shipping') NOT NULL,
line1         VARCHAR(150) NOT NULL,
line2         VARCHAR(150) NULL,
city          VARCHAR(80)  NOT NULL,
state         VARCHAR(80)  NOT NULL,
postal_code   VARCHAR(20)  NOT NULL,
country       VARCHAR(60)  NOT NULL,
is_default    BOOLEAN NOT NULL DEFAULT FALSE,
created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT fk_addresses_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Billing / shipping addresses belonging to a user';
 
CREATE INDEX idx_addresses_user ON addresses (user_id, address_type);
 

CREATE TABLE categories (

category_id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
parent_category_id  INT UNSIGNED NULL,
name                VARCHAR(100) NOT NULL,
slug                VARCHAR(120) NOT NULL,
description         TEXT NULL,
created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT uq_categories_slug UNIQUE (slug),
CONSTRAINT fk_categories_parent FOREIGN KEY (parent_category_id) REFERENCES categories(category_id)
    ON DELETE SET NULL ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Self-referencing tree of product categories / sub-categories';
 
CREATE TABLE brands (

brand_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
name        VARCHAR(100) NOT NULL,
slug        VARCHAR(120) NOT NULL,
logo_url    VARCHAR(255) NULL,
website     VARCHAR(255) NULL,

CONSTRAINT uq_brands_name UNIQUE (name),
CONSTRAINT uq_brands_slug UNIQUE (slug)
)ENGINE=InnoDB COMMENT='Product manufacturers / brands';
 
CREATE TABLE products (

product_id    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
sku           VARCHAR(64)   NOT NULL,
name          VARCHAR(200)  NOT NULL,
slug          VARCHAR(220)  NOT NULL,
description   TEXT NULL,
brand_id      INT UNSIGNED NULL,
category_id   INT UNSIGNED NOT NULL,
base_price    DECIMAL(10,2) NOT NULL,
is_active     BOOLEAN NOT NULL DEFAULT TRUE,
created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

CONSTRAINT uq_products_sku  UNIQUE (sku),
CONSTRAINT uq_products_slug UNIQUE (slug),
CONSTRAINT chk_products_price CHECK (base_price >= 0),
CONSTRAINT fk_products_brand FOREIGN KEY (brand_id) REFERENCES brands(brand_id)
    ON DELETE SET NULL ON UPDATE CASCADE,
CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Sellable products (parent of variants)';
 
CREATE INDEX idx_products_category ON products (category_id, is_active);
CREATE FULLTEXT INDEX ft_products_search ON products (name, description);
 
CREATE TABLE product_images (

image_id    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
product_id  BIGINT UNSIGNED NOT NULL,
image_url   VARCHAR(255) NOT NULL,
alt_text    VARCHAR(150) NULL,
sort_order  SMALLINT UNSIGNED NOT NULL DEFAULT 0,
is_primary  BOOLEAN NOT NULL DEFAULT FALSE,

CONSTRAINT fk_product_images_product FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Gallery images per product';
 
CREATE TABLE attributes (

attribute_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
name          VARCHAR(60) NOT NULL,

CONSTRAINT uq_attributes_name UNIQUE (name)
)ENGINE=InnoDB COMMENT='Variant attribute types, e.g. Color, Size';
 
CREATE TABLE attribute_values (

value_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
attribute_id  INT UNSIGNED NOT NULL,
value         VARCHAR(60) NOT NULL,

CONSTRAINT uq_attribute_values UNIQUE (attribute_id, value),
CONSTRAINT fk_attribute_values_attr FOREIGN KEY (attribute_id) REFERENCES attributes(attribute_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Allowed values for each attribute, e.g. Red, Blue / S, M, L';
 
CREATE TABLE product_variants (

variant_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
product_id   BIGINT UNSIGNED NOT NULL,
sku          VARCHAR(64) NOT NULL,
price        DECIMAL(10,2) NOT NULL,
weight_grams INT UNSIGNED NULL,
created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT uq_variants_sku UNIQUE (sku),
CONSTRAINT chk_variants_price CHECK (price >= 0),
CONSTRAINT fk_variants_product FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Purchasable SKUs - a concrete combination of attribute values for a product';
 
CREATE TABLE variant_attribute_values (

variant_id  BIGINT UNSIGNED NOT NULL,
value_id    INT UNSIGNED    NOT NULL,

PRIMARY KEY (variant_id, value_id),
CONSTRAINT fk_vav_variant FOREIGN KEY (variant_id) REFERENCES product_variants(variant_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_vav_value FOREIGN KEY (value_id) REFERENCES attribute_values(value_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Maps each variant to its set of attribute values (Color=Red, Size=M ...)';
 
-- Inventory
 
CREATE TABLE inventory (

inventory_id       BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
variant_id         BIGINT UNSIGNED NOT NULL,
quantity_on_hand   INT NOT NULL DEFAULT 0,
quantity_reserved  INT NOT NULL DEFAULT 0,
reorder_level      INT NOT NULL DEFAULT 10,
warehouse_location VARCHAR(100) NULL,
updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

CONSTRAINT uq_inventory_variant UNIQUE (variant_id),
CONSTRAINT chk_inventory_onhand CHECK (quantity_on_hand >= 0),
CONSTRAINT chk_inventory_reserved CHECK (quantity_reserved >= 0),
CONSTRAINT fk_inventory_variant FOREIGN KEY (variant_id) REFERENCES product_variants(variant_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Stock levels per variant';


-- Cart

CREATE TABLE cart (

 cart_id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id          BIGINT UNSIGNED NULL,
 session_tokens   CHAR(64) NULL,
 status           ENUM('active','converted','abadoned') NOT NULL DEFAULT 'active',
 created_at       DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 
 CONSTRAINT fk_carts_user FOREIGN KEY (user_id) REFERENCES users(user_id)
     ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Shopping carts for logged-in users or guest sessions';


CREATE TABLE cart_item (

cart_item_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
cart_id      BIGINT UNSIGNED NOT NULL,
variant_id   BIGINT UNSIGNED NOT NULL,
quantity      INT DEFAULT 1,
unite_price  DECIMAL(10,2) NOT NULL,
added_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ,

CONSTRAINT UNIQUE_CART_ITEM UNIQUE(cart_id, variant_id),
CONSTRAINT chk_cart_items_qty CHECK (quantity > 0),
CONSTRAINT fk_cart_items_cart FOREIGN KEY (cart_id) REFERENCES cart(cart_id)
  ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT FK_varient_id FOREIGN KEY (variant_id) REFERENCES product_variants(variant_id)
ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT = 'Line items inside a cart';
 

-- Order, Payment, Shipping

CREATE TABLE shipping_methods (

shipping_method_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
name               VARCHAR(80) NOT NULL,
carrier            VARCHAR(80) NOT NULL,
base_cost          DECIMAL(8,2) NOT NULL DEFAULT 0,
estimated_days     TINYINT UNSIGNED NOT NULL DEFAULT 3,

CONSTRAINT uq_shipping_methods_name UNIQUE (name)
)ENGINE=InnoDB COMMENT='Available shipping/carrier options';


CREATE TABLE payment_methods (

payment_method_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
user_id           BIGINT UNSIGNED NOT NULL,
type              ENUM('card','paypal','bank_transfer','wallet') NOT NULL,
provider          VARCHAR(60) NULL,
account_last4     VARCHAR(4) NULL,
is_default        BOOLEAN NOT NULL DEFAULT FALSE,
created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT fk_payment_methods_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Saved payment instruments per user';



CREATE TABLE orders (

order_id             BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
order_no             VARCHAR(20) NOT NULL,
user_id              BIGINT UNSIGNED NOT NULL,
billing_address_id   BIGINT UNSIGNED NOT NULL,
shipping_address_id  BIGINT UNSIGNED NOT NULL,
shipping_method_id   INT UNSIGNED NOT NULL,
status               ENUM('pending','confirmed','processing','shipped','delivered','cancelled','refunded'),
sub_total            DECIMAL(10,2) NOT NULL,
tax_amount           DECIMAL(10,2) NOT NULL DEFAULT 0,
shipping_cost        DECIMAL(10,2) NOT NULL DEFAULT 0,
discount             DECIMAL(10,2) NOT NULL DEFAULT 0,
total_amount         DECIMAL(10,2) NOT NULL ,
placed_at            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
updated_at           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

CONSTRAINT UNIQUE_orders UNIQUE(order_id),
CONSTRAINT chk_orders_totals CHECK (total_amount >= 0 AND sub_total >= 0),
CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
CONSTRAINT fk_billing_address_id FOREIGN KEY(billing_address_id)   REFERENCES addresses(address_id) 
    ON DELETE RESTRICT ON UPDATE CASCADE,
CONSTRAINT fk_orders_shipping_addr FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
CONSTRAINT fk_orders_shipping_method FOREIGN KEY (shipping_method_id) REFERENCES shipping_methods(shipping_method_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Customer orders (financial record - never hard-deleted)';
     
CREATE INDEX idx_order_user_status ON orders(user_id,status);
CREATE INDEX idx_order_placed_at ON orders(placed_at);


CREATE TABLE order_items (

order_item_id  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
order_id       BIGINT UNSIGNED NOT NULL,
variant_id     BIGINT UNSIGNED NOT NULL,
product_name_snapshot VARCHAR(200) NOT NULL,
sku_snapshot   VARCHAR(64) NOT NULL,
quantity       INT NOT NULL,
unit_price     DECIMAL(10,2) NOT NULL,
line_total     DECIMAL(10,2) NOT NULL,

CONSTRAINT chk_order_items_qty CHECK (quantity > 0),
CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_order_items_variant FOREIGN KEY (variant_id) REFERENCES product_variants(variant_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Line items within an order; snapshots preserve historical pricing/naming';
 
CREATE TABLE payments (

payment_id        BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
order_id          BIGINT UNSIGNED NOT NULL,
payment_method_id BIGINT UNSIGNED NULL,
amount            DECIMAL(10,2) NOT NULL,
currency          CHAR(3) NOT NULL DEFAULT 'INR',
status            ENUM('pending','authorized','captured','failed','refunded') NOT NULL DEFAULT 'pending',
transaction_ref   VARCHAR(120) NULL,
paid_at           DATETIME NULL,

CONSTRAINT chk_payments_amount CHECK (amount >= 0),
CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_payments_method FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id)
    ON DELETE SET NULL ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Payment transactions against an order (an order may be paid in multiple captures)';

-- COUPONS for the user 

CREATE TABLE coupons (
coupon_id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
code              VARCHAR(40) NOT NULL,
description       VARCHAR(255) NULL,
discount_type     ENUM('percentage','fixed') NOT NULL,
discount_value    DECIMAL(8,2) NOT NULL,
min_order_amount  DECIMAL(10,2) NOT NULL DEFAULT 0,
max_uses          INT UNSIGNED NULL,
times_used        INT UNSIGNED NOT NULL DEFAULT 0,
valid_from        DATETIME NOT NULL,
valid_until       DATETIME NOT NULL,
is_active         BOOLEAN NOT NULL DEFAULT TRUE,
CONSTRAINT uq_coupons_code UNIQUE (code),
CONSTRAINT chk_coupons_value CHECK (discount_value > 0),
CONSTRAINT chk_coupons_dates CHECK (valid_until > valid_from)
)ENGINE=InnoDB COMMENT='Promotional discount codes';



CREATE TABLE order_coupons (

order_id          BIGINT UNSIGNED NOT NULL,
coupon_id         INT  UNSIGNED NOT NULL,
discount_applied  DECIMAL(10,2) NOT NULL,

PRIMARY KEY (order_id,coupon_id),
CONSTRAINT fk_order_id FOREIGN KEY(order_id) REFERENCES orders (order_id)
   ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_coupon_id FOREIGN KEY(coupon_id) REFERENCES coupons(coupon_id)
   ON DELETE RESTRICT ON UPDATE CASCADE

)ENGINE=InnoDB COMMENT='Coupons redeemed against a specific order';

-- REVIEWS

CREATE TABLE reviews (

review_id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
product_id     BIGINT UNSIGNED NOT NULL,
user_id        BIGINT UNSIGNED NOT NULL,
order_item_id  BIGINT UNSIGNED NULL, 
rating         TINYINT UNSIGNED NOT NULL,
title          VARCHAR(150) NULL,
comment        TEXT NULL,
is_approved    BOOLEAN NOT NULL DEFAULT FALSE,
created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT uq_reviews_user_product UNIQUE (user_id, product_id), -- user cannot make two reviews
CONSTRAINT chk_reviews_rating CHECK (rating BETWEEN 1 AND 5),
CONSTRAINT fk_reviews_product FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_reviews_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_reviews_order_item FOREIGN KEY (order_item_id) REFERENCES order_items(order_item_id)
    ON DELETE SET NULL ON UPDATE CASCADE -- review can still happen without it so null
)ENGINE=InnoDB COMMENT='Customer product reviews; order_item_id flags verified purchases';

-- WISHLISTS


CREATE TABLE wishlists (

wishlist_id  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
user_id      BIGINT UNSIGNED NOT NULL,
name         VARCHAR(100) NOT NULL DEFAULT 'My Wishlist',
created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

CONSTRAINT fk_wishlists_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Named wishlists per user';
 


CREATE TABLE wishlist_items (

wishlist_id  BIGINT UNSIGNED NOT NULL,
product_id   BIGINT UNSIGNED NOT NULL,
added_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

PRIMARY KEY (wishlist_id, product_id),
CONSTRAINT fk_wishlist_items_wishlist FOREIGN KEY (wishlist_id) REFERENCES wishlists(wishlist_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_wishlist_items_product FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Products saved inside a wishlist';


CREATE TABLE audit_log (

log_id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
table_name  VARCHAR(64) NOT NULL,
record_id   BIGINT UNSIGNED NOT NULL,
action      ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
change_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
changed_by  BIGINT UNSIGNED NULL,
old_values  JSON NULL,
new_values  JSON NULL,

CONSTRAINT fk_changedby FOREIGN KEY(changed_by) REFERENCES users(user_id)
  ON DELETE SET NULL ON UPDATE CASCADE 
  

)ENGINE = InnoDB COMMENT= 'Generic change-history log used by triggers below';

CREATE INDEX idx_audit_logs_table_record ON audit_log (table_name, record_id);

DELIMITER ;;

CREATE TRIGGER trg_users_before_insert
BEFORE INSERT ON users
FOR EACH ROW
BEGIN
    IF NEW.uuid IS NULL OR NEW.uuid = '' THEN
        SET NEW.uuid = UUID();
    END IF;
END;;

-- Keep an audit trail whenever an order's status changes
CREATE TRIGGER trg_orders_after_update
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO audit_logs (table_name, record_id, action, changed_by, old_values, new_values)
        VALUES (
            'orders',
            NEW.order_id,
            'UPDATE',
            NULL,
            JSON_OBJECT('status', OLD.status),
            JSON_OBJECT('status', NEW.status)
        );
    END IF;
END;;

-- Prevent inventory from ever going negative through direct updates
CREATE TRIGGER trg_inventory_before_update
BEFORE UPDATE ON inventory
FOR EACH ROW
BEGIN
    IF NEW.quantity_on_hand < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'quantity_on_hand cannot be negative';
    END IF;
END;;

DELIMITER ;



CREATE OR REPLACE VIEW vw_product_catalog AS
SELECT
    p.product_id,
    p.sku,
    p.name,
    p.base_price,
    b.name AS brand_name,
    c.name AS category_name,
    COALESCE(SUM(i.quantity_on_hand - i.quantity_reserved), 0) AS available_stock,
    ROUND(AVG(r.rating), 2) AS avg_rating,
    COUNT(DISTINCT r.review_id) AS review_count
FROM products p
LEFT JOIN brands b            ON b.brand_id = p.brand_id
LEFT JOIN categories c        ON c.category_id = p.category_id
LEFT JOIN product_variants v  ON v.product_id = p.product_id
LEFT JOIN inventory i         ON i.variant_id = v.variant_id
LEFT JOIN reviews r           ON r.product_id = p.product_id AND r.is_approved = TRUE
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.sku, p.name, p.base_price, b.name, c.name;

-- Order summary view: one row per order with customer and item count
CREATE OR REPLACE VIEW vw_order_summary AS
SELECT
    o.order_id,
    o.order_no,
    CONCAT(u.first_name, ' ', u.last_name) AS customer_name,
    o.status,
    o.total_amount,
    COUNT(oi.order_item_id) AS item_count,
    o.placed_at
FROM orders o
JOIN users u ON u.user_id = o.user_id
LEFT JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.order_no, customer_name, o.status, o.total_amount, o.placed_at;

SET FOREIGN_KEY_CHECKS = 1;

