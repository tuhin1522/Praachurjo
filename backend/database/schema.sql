-- ============================================
-- Praachurjo Database Schema
-- PostgreSQL 14+
-- Created: 2026-02-05
-- ============================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- ENUMS & CUSTOM TYPES
-- ============================================

CREATE TYPE user_status AS ENUM ('active', 'inactive', 'suspended', 'deleted');
CREATE TYPE verification_status AS ENUM ('pending', 'verified', 'rejected');
CREATE TYPE order_status AS ENUM ('pending', 'confirmed', 'processing', 'shipped', 'delivered', 'cancelled', 'returned');
CREATE TYPE payment_status AS ENUM ('pending', 'completed', 'failed', 'refunded');
CREATE TYPE payment_method AS ENUM ('cash', 'bkash', 'nagad', 'rocket', 'card', 'bank_transfer');
CREATE TYPE delivery_status AS ENUM ('pending', 'assigned', 'picked_up', 'in_transit', 'delivered', 'failed');
CREATE TYPE payout_status AS ENUM ('pending', 'processing', 'completed', 'failed');
CREATE TYPE seller_type AS ENUM ('sme', 'supplier');
CREATE TYPE product_status AS ENUM ('active', 'inactive', 'out_of_stock', 'discontinued');
CREATE TYPE vehicle_type AS ENUM ('bicycle', 'motorcycle', 'van', 'truck');
CREATE TYPE notification_type AS ENUM ('order', 'payment', 'delivery', 'review', 'system', 'promotion');

-- ============================================
-- CORE USER & IDENTITY TABLES
-- ============================================

CREATE TABLE users (
    user_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    auth_provider_id VARCHAR(255) UNIQUE,
    name VARCHAR(255) NOT NULL,
    phone VARCHAR(20) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE,
    location TEXT,
    password_hash VARCHAR(255) NOT NULL,
    status user_status DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    last_login_at TIMESTAMP WITH TIME ZONE
);

CREATE TABLE customers (
    user_id UUID PRIMARY KEY REFERENCES users(user_id) ON DELETE CASCADE,
    preferred_delivery_phone VARCHAR(20),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE smes (
    sme_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    trade_license VARCHAR(100) UNIQUE,
    category VARCHAR(100),
    product_category_required VARCHAR(255),
    age_years INTEGER CHECK (age_years >= 0),
    rating DECIMAL(3,2) CHECK (rating >= 0 AND rating <= 5.0),
    image TEXT,
    status user_status DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(owner_user_id)
);

CREATE TABLE suppliers (
    supplier_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    contact_person VARCHAR(255),
    verification_status verification_status DEFAULT 'pending',
    trade_license VARCHAR(100) UNIQUE,
    category VARCHAR(100),
    product_category_required VARCHAR(255),
    age_years INTEGER CHECK (age_years >= 0),
    image TEXT,
    rating DECIMAL(3,2) CHECK (rating >= 0 AND rating <= 5.0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id)
);

CREATE TABLE riders (
    rider_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    verification_status verification_status DEFAULT 'pending',
    vehicle_type vehicle_type,
    home_district VARCHAR(100),
    home_upazila VARCHAR(100),
    status user_status DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id)
);

-- ============================================
-- PRODUCT CATALOG - SME
-- ============================================

CREATE TABLE sme_products (
    product_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    sme_id UUID NOT NULL REFERENCES smes(sme_id) ON DELETE CASCADE,
    sku VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    base_category VARCHAR(100) NOT NULL,
    sub_category VARCHAR(100),
    status product_status DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE sme_product_offers (
    offer_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    sme_id UUID NOT NULL REFERENCES smes(sme_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES sme_products(product_id) ON DELETE CASCADE,
    stock_qty INTEGER NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    price_per_unit DECIMAL(10,2) NOT NULL CHECK (price_per_unit >= 0),
    min_order_qty INTEGER DEFAULT 1 CHECK (min_order_qty > 0),
    status product_status DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE sme_product_reviews (
    review_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id UUID NOT NULL REFERENCES sme_products(product_id) ON DELETE CASCADE,
    sme_id UUID NOT NULL REFERENCES smes(sme_id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    sentiment_label VARCHAR(20),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- PRODUCT CATALOG - SUPPLIER
-- ============================================

CREATE TABLE supplier_products (
    product_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    supplier_id UUID NOT NULL REFERENCES suppliers(supplier_id) ON DELETE CASCADE,
    sku VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    base_category VARCHAR(100) NOT NULL,
    sub_category VARCHAR(100),
    status product_status DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE supplier_product_offers (
    offer_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    supplier_id UUID NOT NULL REFERENCES suppliers(supplier_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES supplier_products(product_id) ON DELETE CASCADE,
    stock_qty INTEGER NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    price_per_unit DECIMAL(10,2) NOT NULL CHECK (price_per_unit >= 0),
    min_order_qty INTEGER DEFAULT 1 CHECK (min_order_qty > 0),
    status product_status DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE supplier_product_reviews (
    review_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id UUID NOT NULL REFERENCES supplier_products(product_id) ON DELETE CASCADE,
    supplier_id UUID NOT NULL REFERENCES suppliers(supplier_id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    sentiment_label VARCHAR(20),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ORDERS & ITEMS
-- ============================================

CREATE TABLE orders (
    order_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    customer_user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    seller_id UUID NOT NULL,
    seller_type seller_type NOT NULL,
    rider_id UUID REFERENCES riders(rider_id) ON DELETE SET NULL,
    delivery_address_line1 VARCHAR(255) NOT NULL,
    delivery_address_line2 VARCHAR(255),
    delivery_district VARCHAR(100) NOT NULL,
    delivery_upazila VARCHAR(100),
    delivery_phone VARCHAR(20) NOT NULL,
    status order_status DEFAULT 'pending',
    total_amount DECIMAL(12,2) NOT NULL CHECK (total_amount >= 0),
    total_items INTEGER NOT NULL CHECK (total_items > 0),
    payment_status payment_status DEFAULT 'pending',
    payment_method payment_method,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE order_items (
    order_item_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id UUID NOT NULL,
    offer_id UUID NOT NULL,
    seller_type seller_type NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    line_total DECIMAL(12,2) NOT NULL CHECK (line_total >= 0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- PAYMENTS
-- ============================================

CREATE TABLE payments (
    payment_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE RESTRICT,
    payer_user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    payee_id UUID NOT NULL,
    payee_type seller_type NOT NULL,
    amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
    method payment_method NOT NULL,
    provider VARCHAR(100),
    transaction_id VARCHAR(255) UNIQUE,
    status payment_status DEFAULT 'pending',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- DELIVERY & RIDERS
-- ============================================

CREATE TABLE deliveries (
    delivery_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    rider_id UUID NOT NULL REFERENCES riders(rider_id) ON DELETE RESTRICT,
    pickup_district VARCHAR(100) NOT NULL,
    pickup_upazila VARCHAR(100),
    dropoff_district VARCHAR(100) NOT NULL,
    dropoff_upazila VARCHAR(100),
    route_tag VARCHAR(100),
    status delivery_status DEFAULT 'pending',
    reward_amount DECIMAL(10,2) CHECK (reward_amount >= 0),
    payout_status payout_status DEFAULT 'pending',
    assigned_at TIMESTAMP WITH TIME ZONE,
    picked_up_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- NOTIFICATIONS
-- ============================================

CREATE TABLE notifications (
    notification_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    type notification_type NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    read BOOLEAN DEFAULT FALSE,
    metadata JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ML FEATURES
-- ============================================

CREATE TABLE ml_features (
    feature_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,
    model_context VARCHAR(100) NOT NULL,
    features JSONB NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- INDEXES FOR PERFORMANCE
-- ============================================

-- User indexes
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_status ON users(status);

-- SME indexes
CREATE INDEX idx_smes_owner_user_id ON smes(owner_user_id);
CREATE INDEX idx_smes_category ON smes(category);
CREATE INDEX idx_smes_status ON smes(status);

-- Supplier indexes
CREATE INDEX idx_suppliers_user_id ON suppliers(user_id);
CREATE INDEX idx_suppliers_category ON suppliers(category);
CREATE INDEX idx_suppliers_verification_status ON suppliers(verification_status);

-- Rider indexes
CREATE INDEX idx_riders_user_id ON riders(user_id);
CREATE INDEX idx_riders_status ON riders(status);
CREATE INDEX idx_riders_district ON riders(home_district);

-- SME Product indexes
CREATE INDEX idx_sme_products_sme_id ON sme_products(sme_id);
CREATE INDEX idx_sme_products_category ON sme_products(base_category, sub_category);
CREATE INDEX idx_sme_products_status ON sme_products(status);
CREATE INDEX idx_sme_product_offers_sme_id ON sme_product_offers(sme_id);
CREATE INDEX idx_sme_product_offers_product_id ON sme_product_offers(product_id);
CREATE INDEX idx_sme_product_reviews_product_id ON sme_product_reviews(product_id);
CREATE INDEX idx_sme_product_reviews_sme_id ON sme_product_reviews(sme_id);
CREATE INDEX idx_sme_product_reviews_user_id ON sme_product_reviews(user_id);

-- Supplier Product indexes
CREATE INDEX idx_supplier_products_supplier_id ON supplier_products(supplier_id);
CREATE INDEX idx_supplier_products_category ON supplier_products(base_category, sub_category);
CREATE INDEX idx_supplier_products_status ON supplier_products(status);
CREATE INDEX idx_supplier_product_offers_supplier_id ON supplier_product_offers(supplier_id);
CREATE INDEX idx_supplier_product_offers_product_id ON supplier_product_offers(product_id);
CREATE INDEX idx_supplier_product_reviews_product_id ON supplier_product_reviews(product_id);
CREATE INDEX idx_supplier_product_reviews_supplier_id ON supplier_product_reviews(supplier_id);
CREATE INDEX idx_supplier_product_reviews_user_id ON supplier_product_reviews(user_id);

-- Order indexes
CREATE INDEX idx_orders_customer_user_id ON orders(customer_user_id);
CREATE INDEX idx_orders_seller ON orders(seller_id, seller_type);
CREATE INDEX idx_orders_rider_id ON orders(rider_id);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_created_at ON orders(created_at DESC);
CREATE INDEX idx_order_items_order_id ON order_items(order_id);
CREATE INDEX idx_order_items_product ON order_items(product_id, seller_type);

-- Payment indexes
CREATE INDEX idx_payments_order_id ON payments(order_id);
CREATE INDEX idx_payments_payer_user_id ON payments(payer_user_id);
CREATE INDEX idx_payments_payee ON payments(payee_id, payee_type);
CREATE INDEX idx_payments_status ON payments(status);
CREATE INDEX idx_payments_created_at ON payments(created_at DESC);

-- Delivery indexes
CREATE INDEX idx_deliveries_order_id ON deliveries(order_id);
CREATE INDEX idx_deliveries_rider_id ON deliveries(rider_id);
CREATE INDEX idx_deliveries_status ON deliveries(status);
CREATE INDEX idx_deliveries_route ON deliveries(pickup_district, dropoff_district);

-- Notification indexes
CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(read);
CREATE INDEX idx_notifications_created_at ON notifications(created_at DESC);

-- ML Feature indexes
CREATE INDEX idx_ml_features_entity ON ml_features(entity_type, entity_id);
CREATE INDEX idx_ml_features_context ON ml_features(model_context);

-- ============================================
-- TRIGGERS FOR UPDATED_AT
-- ============================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply triggers to all tables with updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_customers_updated_at BEFORE UPDATE ON customers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_smes_updated_at BEFORE UPDATE ON smes
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_suppliers_updated_at BEFORE UPDATE ON suppliers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_riders_updated_at BEFORE UPDATE ON riders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sme_products_updated_at BEFORE UPDATE ON sme_products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sme_product_offers_updated_at BEFORE UPDATE ON sme_product_offers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sme_product_reviews_updated_at BEFORE UPDATE ON sme_product_reviews
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_supplier_products_updated_at BEFORE UPDATE ON supplier_products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_supplier_product_offers_updated_at BEFORE UPDATE ON supplier_product_offers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_supplier_product_reviews_updated_at BEFORE UPDATE ON supplier_product_reviews
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_orders_updated_at BEFORE UPDATE ON orders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_payments_updated_at BEFORE UPDATE ON payments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_deliveries_updated_at BEFORE UPDATE ON deliveries
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_ml_features_updated_at BEFORE UPDATE ON ml_features
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- VIEWS FOR COMMON QUERIES
-- ============================================

-- View for all products (SME + Supplier)
CREATE VIEW all_products AS
SELECT 
    product_id, 
    sme_id AS seller_id, 
    'sme'::seller_type AS seller_type,
    sku, 
    name, 
    description,
    base_category, 
    sub_category, 
    status,
    created_at,
    updated_at
FROM sme_products
UNION ALL
SELECT 
    product_id, 
    supplier_id AS seller_id, 
    'supplier'::seller_type AS seller_type,
    sku, 
    name, 
    description,
    base_category, 
    sub_category, 
    status,
    created_at,
    updated_at
FROM supplier_products;

-- View for all product offers
CREATE VIEW all_product_offers AS
SELECT 
    offer_id,
    sme_id AS seller_id,
    'sme'::seller_type AS seller_type,
    product_id,
    stock_qty,
    price_per_unit,
    min_order_qty,
    status,
    created_at,
    updated_at
FROM sme_product_offers
UNION ALL
SELECT 
    offer_id,
    supplier_id AS seller_id,
    'supplier'::seller_type AS seller_type,
    product_id,
    stock_qty,
    price_per_unit,
    min_order_qty,
    status,
    created_at,
    updated_at
FROM supplier_product_offers;

-- View for order details with seller info
CREATE VIEW order_details AS
SELECT 
    o.*,
    u.name AS customer_name,
    u.phone AS customer_phone,
    u.email AS customer_email,
    CASE 
        WHEN o.seller_type = 'sme' THEN s.name
        WHEN o.seller_type = 'supplier' THEN su.contact_person
    END AS seller_name,
    r.user_id AS rider_user_id,
    ur.name AS rider_name,
    ur.phone AS rider_phone
FROM orders o
LEFT JOIN users u ON o.customer_user_id = u.user_id
LEFT JOIN smes s ON o.seller_id = s.sme_id AND o.seller_type = 'sme'
LEFT JOIN suppliers su ON o.seller_id = su.supplier_id AND o.seller_type = 'supplier'
LEFT JOIN riders r ON o.rider_id = r.rider_id
LEFT JOIN users ur ON r.user_id = ur.user_id;

-- ============================================
-- COMMENTS
-- ============================================

COMMENT ON TABLE users IS 'Base user table for all user types';
COMMENT ON TABLE customers IS 'Customer-specific profile data';
COMMENT ON TABLE smes IS 'Small and Medium Enterprise profiles';
COMMENT ON TABLE suppliers IS 'Supplier profiles';
COMMENT ON TABLE riders IS 'Delivery rider profiles';
COMMENT ON TABLE sme_products IS 'Products listed by SMEs';
COMMENT ON TABLE supplier_products IS 'Products listed by Suppliers';
COMMENT ON TABLE orders IS 'Customer orders from SMEs or Suppliers';
COMMENT ON TABLE order_items IS 'Individual items within orders';
COMMENT ON TABLE payments IS 'Payment transactions';
COMMENT ON TABLE deliveries IS 'Delivery tracking information';
COMMENT ON TABLE notifications IS 'User notifications';
COMMENT ON TABLE ml_features IS 'Machine learning feature storage';
