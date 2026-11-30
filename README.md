###E-Commerce Platform: MySQL Database

A relational database schema for an online store, written in MySQL. It covers users and roles, a variant-based product catalog, inventory, carts, orders, payments, coupons, reviews, wishlists, and an audit log. Everything is connected with primary and foreign keys, and the database enforces its own data rules.

This is only the database layer. There is no website, API, or payment gateway. It is the foundation a backend or analytics project would sit on.

## Table of Contents
 
- [Features](#features)
- [Tables](#tables)
- [Key Design Decisions](#key-design-decisions)
- [Triggers and Views](#triggers-and-views)
---


## Features
 
- **26 tables** across identity, catalog, inventory, cart, orders, promotions, engagement, and auditing
- **Referential integrity** on every relationship, with a deliberate `ON DELETE` rule per foreign key (`CASCADE`, `RESTRICT`, or `SET NULL`)
- **Validation in the database** using `CHECK` constraints (ratings 1 to 5, no negative prices or stock, valid coupon dates) and `UNIQUE` constraints (emails, SKUs, slugs)
- **Product variants**: one product (a shoe) can have many sellable SKUs (size x color) without duplicated product data
- **Price snapshots**: order items store the product name, SKU, and price at purchase time, so old receipts never change
- **Triggers** for auto-generated user UUIDs, order-status audit logging, and a negative-stock guard
- **Views** for a live product catalog (stock + average rating) and an order summary
- **Indexes**, including a full-text index for product search


## Tables
 
| Domain | Table | Purpose |
|---|---|---|
| **Identity** | `roles` | Role names (admin, customer, vendor) |
| | `users` | Accounts, with unique email and UUID |
| | `user_roles` | Junction table: users x roles (many-to-many) |
| | `addresses` | Billing and shipping addresses per user |
| **Catalog** | `categories` | Self-referencing category tree |
| | `brands` | Manufacturers |
| | `products` | Parent product (name, description, base price) |
| | `product_images` | Gallery images |
| | `attributes` | Variation types (Color, Size) |
| | `attribute_values` | Allowed values (Black, UK 8) |
| | `product_variants` | The actual sellable SKU with its own price |
| | `variant_attribute_values` | Junction table: variant x attribute value |
| **Inventory** | `inventory` | Stock on hand, reserved, and reorder level per variant |
| **Cart** | `carts` | Active carts (logged-in or guest) |
| | `cart_items` | Items in a cart |
| **Orders** | `shipping_methods` | Carrier and delivery options |
| | `payment_methods` | Saved payment instruments |
| | `orders` | Order header, totals, status |
| | `order_items` | Line items with price snapshots |
| | `payments` | Payment transactions against an order |
| **Promotions** | `coupons` | Discount codes and rules |
| | `order_coupons` | Which coupons were used on which order |
| **Engagement** | `reviews` | Ratings and comments, optionally verified-purchase |
| | `wishlists` | Named wishlists |
| | `wishlist_items` | Products in a wishlist |
| **System** | `audit_logs` | JSON change history written by triggers |



## Key Design Decisions
 
**Why variants?** A customer doesn't buy "a shoe"; they buy "a shoe, UK 8, black". Products hold shared info (name, description), and variants hold what is actually sold (SKU, price, stock). New sizes or colors are just new rows, with no schema changes.
 
**Why snapshots in `order_items`?** `product_name_snapshot`, `sku_snapshot`, and `unit_price` copy the values at purchase time. This breaks the "don't repeat data" rule on purpose: receipts must stay accurate even if a product is later renamed, repriced, or removed.
 
**Why different `ON DELETE` rules?**



## Triggers and Views
 
**Triggers**
 
| Trigger | Fires | What it does |
|---|---|---|
| `trg_users_before_insert` | before insert on `users` | Generates a UUID if none is supplied |
| `trg_orders_after_update` | after update on `orders` | Writes old and new status to `audit_logs` when status changes |
| `trg_inventory_before_update` | before update on `inventory` | Blocks `quantity_on_hand` from going negative |
 
**Views**
 
| View | Returns |
|---|---|
| `vw_product_catalog` | Each active product with brand, category, available stock, average rating, review count |
| `vw_order_summary` | Each order with customer name, status, total, item count |
 



