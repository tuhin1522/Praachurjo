CREATE DATABASE praachurjo;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TYPE seller_type_enum AS ENUM ('SME', 'SUPPLIER');

CREATE TYPE order_status_enum AS ENUM (
    'PENDING', 'CONFIRMED', 'PROCESSING',
    'SHIPPED', 'DELIVERED', 'CANCELLED'
);

CREATE TYPE payment_status_enum AS ENUM (
    'PENDING', 'PAID', 'FAILED', 'REFUNDED'
);

CREATE TYPE verification_status_enum AS ENUM (
    'PENDING', 'APPROVED', 'REJECTED'
);

CREATE TYPE email_status_enum AS ENUM (
    'PENDING', 'VERIFIED'
);


CREATE TABLE users (
    user_id UUID PRIMARY KEY,
    auth_provider_id TEXT,
    name TEXT NOT NULL,
    phone TEXT UNIQUE,
    email TEXT UNIQUE,
    location TEXT,
    password TEXT,
    status TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE smes (
    sme_id UUID PRIMARY KEY,
    owner_user_id UUID NOT NULL REFERENCES users(user_id),
    name TEXT NOT NULL,
    trade_license TEXT,
    category TEXT,
    product_category_required TEXT,
    age_years INT,
    rating NUMERIC(2,1),
    image TEXT,
    email_status email_status_enum,
    admin_verification_status verification_status_enum,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE suppliers (
    supplier_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id),
    contact_person TEXT,
    verification_status verification_status_enum,
    trade_license TEXT,
    category TEXT,
    product_category_required TEXT,
    age_years INT,
    image TEXT,
    rating NUMERIC(2,1),
    email_status email_status_enum,
    admin_verification_status verification_status_enum,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE sme_products (
    product_id UUID PRIMARY KEY,
    sme_id UUID NOT NULL REFERENCES smes(sme_id),
    sku TEXT,
    name TEXT NOT NULL,
    base_category TEXT,
    sub_category TEXT,
    status TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE supplier_products (
    product_id UUID PRIMARY KEY,
    supplier_id UUID NOT NULL REFERENCES suppliers(supplier_id),
    sku TEXT,
    name TEXT NOT NULL,
    base_category TEXT,
    sub_category TEXT,
    status TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE sme_product_offers (
    offer_id UUID PRIMARY KEY,
    sme_id UUID NOT NULL REFERENCES smes(sme_id),
    product_id UUID NOT NULL REFERENCES sme_products(product_id),
    stock_qty INT,
    price_per_unit NUMERIC(10,2),
    min_order_qty INT,
    status TEXT,
    created_at TIMESTAMPTZ NOT NULL,
    end_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE supplier_product_offers (
    offer_id UUID PRIMARY KEY,
    supplier_id UUID NOT NULL REFERENCES suppliers(supplier_id),
    product_id UUID NOT NULL REFERENCES supplier_products(product_id),
    stock_qty INT,
    price_per_unit NUMERIC(10,2),
    min_order_qty INT,
    status TEXT,
    created_at TIMESTAMPTZ NOT NULL,
    end_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE sme_product_reviews (
    review_id UUID PRIMARY KEY,
    product_id UUID NOT NULL REFERENCES sme_products(product_id),
    sme_id UUID NOT NULL REFERENCES smes(sme_id),
    user_id UUID NOT NULL REFERENCES users(user_id),
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    sentiment_label TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE supplier_product_reviews (
    review_id UUID PRIMARY KEY,
    product_id UUID NOT NULL REFERENCES supplier_products(product_id),
    supplier_id UUID NOT NULL REFERENCES suppliers(supplier_id),
    user_id UUID NOT NULL REFERENCES users(user_id),
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    sentiment_label TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE orders (
    order_id UUID PRIMARY KEY,
    customer_user_id UUID NOT NULL REFERENCES users(user_id),
    seller_id UUID NOT NULL,
    seller_type seller_type_enum NOT NULL,
    delivery_address_line1 TEXT,
    delivery_address_line2 TEXT,
    delivery_location TEXT,
    delivery_phone TEXT,
    status order_status_enum,
    total_amount NUMERIC(12,2) CHECK (total_amount >= 0),
    total_items INT CHECK (total_items >= 0),
    payment_status payment_status_enum,
    payment_method TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE order_items (
    order_item_id UUID PRIMARY KEY,
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id UUID NOT NULL,
    offer_id UUID NOT NULL,
    seller_type seller_type_enum NOT NULL,
    quantity INT NOT NULL,
    unit_price NUMERIC(10,2),
    total_price NUMERIC(12,2)
);

CREATE TABLE payments (
    payment_id UUID PRIMARY KEY,
    order_id UUID NOT NULL REFERENCES orders(order_id),
    payer_user_id UUID NOT NULL REFERENCES users(user_id),
    payee_id UUID NOT NULL,
    payee_type seller_type_enum NOT NULL,
    amount NUMERIC(12,2),
    method TEXT,
    provider TEXT,
    status payment_status_enum,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE deliveries (
    delivery_id UUID PRIMARY KEY,
    order_id UUID NOT NULL REFERENCES orders(order_id),
    pickup_location TEXT,
    dropoff_location TEXT,
    route_tag TEXT,
    status TEXT,
    reward_amount NUMERIC(10,2),
    payout_status TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE notifications (
    notification_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id),
    type TEXT,
    message TEXT,
    read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_orders_customer ON orders(customer_user_id);
CREATE INDEX idx_orders_seller ON orders(seller_id, seller_type);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_payments_order ON payments(order_id);
CREATE INDEX idx_notifications_user ON notifications(user_id);
