SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0; -- it dont check the constraits of foreign key
DROP DATABASE IF EXISTS ecommerce_db;
CREATE DATABASE ecommerse_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE ecommerse_db;
CREATE TABLE  roles (

role_id     TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
role_name   VARCHAR(50) NOT NULL,
description VARCHAR(250) NULL,

CONSTRAINT unique_roles UNIQUE (role_name)
)ENGINE =InnoDB COMMENT ='System roles used for RBAC(admin, customer, vebder, support...)';


CREATE TABLE users (
user_id           BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
uuid              CHAR(36) NOT NULL,
first_name        VARCHAR(60)  NOT NULL,
last_name         VARCHAR(60)  NOT NULL,
email             VARCHAR(150) NOT NULL,
phone             VARCHAR(20)  NULL,
password_hash     VARCHAR(225) NOT NULL,
is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
email_verifed_at  DATETIME     NULL,
created_at        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
updated_at        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
CONSTRAINT email     UNIQUE(email)
)ENGINE =InnoDB COMMENT ='Application and usser(customers, staff, ventor)';
CREATE INDEX idx_user_active ON users(is_active);

CREATE TABLE user_roles (

user_id     BIGINT  UNSIGNED   NOT NULL,
role_id     TINYINT UNSIGNED   NOT NULL,
granted_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

PRIMARY KEY (user_id, role_id), -- it hepls to not same user/roles pair become inserted twice 
CONSTRAINT fk_user_roles_user FOREIGN KEY (user_id) REFERENCES user(user_id)
   ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_user_roles_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
   ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Many-to-many: which roles each user holds';


CREATE TABLE address (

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
) ENGINE=InnoDB COMMENT='Billing / shipping addresses belonging to a user';
 
CREATE INDEX idx_addresses_user ON address (user_id, address_type);


CREATE TABLE categories (
categories_id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
parent_categories_id  INT UNSIGNED NULL,
name                  VARCHAR(100) NOT NULL,
slug                  VARCHAR(20)  NOT NULL,
description           TEXT NULL,
create_it             DATETIME NOT NULL DEFAULT  CURRENT_TIMESTAMP,
CONSTRAINT categories_slug_unique UNIQUE(slug),
CONSTRAINT parent_categories_reference FOREIGN KEY(parent_categories_id)
REFERENCES categories(categories_id)
ON DELETE SET NULL ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='SELF REFERENCE TREE OF PRODUCT CATAGORIES / SUB CATAGORIES';

CREATE TABLE brands (
brand_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
name        VARCHAR(100) NOT NULL,
slug        VARCHAR(120) NOT NULL,
log_url     VARCHAR(200) NOT NULL,
website     VARCHAR(200) NOT NULL,
CONSTRAINT unique_name UNIQUE(name),
CONSTRAINT unique_slug UNIQUE(slug)
)ENGINE=InnoDB COMMENT ='product manufactures/brands';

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
CONSTRAINT check_product_price CHECK(base_price>=0), -- some product have free trials and free books so base_price should be in 0
CONSTRAINT fk_products_brand FOREIGN KEY (brand_id) REFERENCES brands(brand_id) 
 ON DELETE SET NULL ON UPDATE CASCADE,
CONSTRAINT fk_product_catagories FOREIGN KEY (category_id) REFERENCES categories(categories_id)
 ON DELETE RESTRICT ON UPDATE CASCADE
)ENGINE = InnoDB COMMENT='Sellable products (parent of variants)' ;


CREATE TABLE product_images (

image_id    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
product_id  BIGINT UNSIGNED NOT NULL,
image_url   VARCHAR(255) NOT NULL,
alt_text    VARCHAR(150) NULL,
sort_order  SMALLINT UNSIGNED NOT NULL DEFAULT 0,
is_primary  BOOLEAN NOT NULL DEFAULT FALSE,

CONSTRAINT fk_product_images_product FOREIGN KEY (product_id) REFERENCES products(product_id)
   ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Gallery images per product';

CREATE TABLE attributess (
attribute_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
name          VARCHAR(60) NOT NULL,
CONSTRAINT uq_attributes_name UNIQUE (name)
) ENGINE=InnoDB COMMENT='Variant attribute types, e.g. Color, Size';

CREATE TABLE attribute_values (

valid_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
attribute_id INT UNSIGNED NOT NULL,
value        VARCHAR(60)  NOT NULL,
CONSTRAINT attribute_id_value_unique UNIQUE(attribute_id,value),
CONSTRAINT FK_attribute_id FOREIGN KEY (attribute_id) REFERENCES attributess(attribute_id)
)ENGINE = InnoDB COMMENT = 'Allowed values for each attribute, e.g. Red, Blue / S, M, L';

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


CREATE TABLE variant_attribute_values (-- junction table it connects variants and values like the user_roles table

variant_id  BIGINT UNSIGNED NOT NULL,
value_id    INT UNSIGNED    NOT NULL,

PRIMARY KEY (variant_id, value_id),
CONSTRAINT fk_vav_variant FOREIGN KEY (variant_id) REFERENCES product_variants(variant_id)
      ON DELETE CASCADE ON UPDATE CASCADE,
CONSTRAINT fk_vav_value FOREIGN KEY (value_id) REFERENCES attribute_values(value_id)
      ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE=InnoDB COMMENT='Maps each variant to its set of attribute values (Color=Red, Size=M ...)';
 
-- INVENTORY ONE-ONE RELATIONSHIP


CREATE TABLE inventory ( 

inventory_id        BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
varient_id          BIGINT UNSIGNED NOT NULL,
qu_on_hands         INT NOT NULL DEFAULT 0,
qu_on_reserved      INT NOT NULL DEFAULT 0,
record_level        INT NOT NULL DEFAULT 10,
warehouse_location  VARCHAR(100) NULL,
update_at           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
CONSTRAINT UNIQUE_VARIENT_ID UNIQUE(varient_id),
CONSTRAINT Check_qu_on_hands CHECK(qu_on_hands>=0),
CONSTRAINT Check_qu_on_reserved CHECK(qu_on_reserved>=0),
CONSTRAINT FK_varient_id FOREIGN KEY (varient_id) REFERENCES product_variants(variant_id )
  ON DELETE CASCADE ON UPDATE CASCADE
)ENGINE = InnoDB COMMENT = 'STOCK LEVEL PER VARIENT...';

SELECT * FROM inventory;