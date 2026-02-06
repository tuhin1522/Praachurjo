-- ============================================
-- Seed Data for Development/Testing
-- ============================================

-- Sample Users
INSERT INTO users (user_id, name, phone, email, location, password_hash, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440001', 'John Doe', '01711111111', 'john@example.com', 'Dhaka', '$2b$10$abcdefghijklmnopqrstuvwxyz', 'active'),
    ('550e8400-e29b-41d4-a716-446655440002', 'Jane Smith', '01722222222', 'jane@example.com', 'Chittagong', '$2b$10$abcdefghijklmnopqrstuvwxyz', 'active'),
    ('550e8400-e29b-41d4-a716-446655440003', 'Bob Wilson', '01733333333', 'bob@example.com', 'Sylhet', '$2b$10$abcdefghijklmnopqrstuvwxyz', 'active'),
    ('550e8400-e29b-41d4-a716-446655440004', 'Alice Johnson', '01744444444', 'alice@example.com', 'Rajshahi', '$2b$10$abcdefghijklmnopqrstuvwxyz', 'active'),
    ('550e8400-e29b-41d4-a716-446655440005', 'Mike Brown', '01755555555', 'mike@example.com', 'Khulna', '$2b$10$abcdefghijklmnopqrstuvwxyz', 'active');

-- Sample Customers
INSERT INTO customers (user_id, preferred_delivery_phone) VALUES
    ('550e8400-e29b-41d4-a716-446655440001', '01711111111'),
    ('550e8400-e29b-41d4-a716-446655440002', '01722222222');

-- Sample SMEs
INSERT INTO smes (sme_id, owner_user_id, name, trade_license, category, age_years, rating, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440101', '550e8400-e29b-41d4-a716-446655440003', 'Bob Electronics', 'TL-001', 'Electronics', 5, 4.5, 'active'),
    ('550e8400-e29b-41d4-a716-446655440102', '550e8400-e29b-41d4-a716-446655440004', 'Alice Fashion Store', 'TL-002', 'Fashion', 3, 4.2, 'active');

-- Sample Suppliers
INSERT INTO suppliers (supplier_id, user_id, contact_person, verification_status, trade_license, category, age_years, rating) VALUES
    ('550e8400-e29b-41d4-a716-446655440201', '550e8400-e29b-41d4-a716-446655440005', 'Mike Brown', 'verified', 'TL-101', 'Wholesale', 10, 4.7);

-- Sample Riders
INSERT INTO riders (rider_id, user_id, verification_status, vehicle_type, home_district, home_upazila, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440301', '550e8400-e29b-41d4-a716-446655440001', 'verified', 'motorcycle', 'Dhaka', 'Mirpur', 'active');

-- Sample SME Products
INSERT INTO sme_products (product_id, sme_id, sku, name, description, base_category, sub_category, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440401', '550e8400-e29b-41d4-a716-446655440101', 'SKU-SME-001', 'Smartphone X', 'Latest model smartphone', 'Electronics', 'Mobile', 'active'),
    ('550e8400-e29b-41d4-a716-446655440402', '550e8400-e29b-41d4-a716-446655440102', 'SKU-SME-002', 'T-Shirt Premium', 'Cotton t-shirt', 'Fashion', 'Clothing', 'active');

-- Sample SME Product Offers
INSERT INTO sme_product_offers (offer_id, sme_id, product_id, stock_qty, price_per_unit, min_order_qty, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440501', '550e8400-e29b-41d4-a716-446655440101', '550e8400-e29b-41d4-a716-446655440401', 100, 25000.00, 1, 'active'),
    ('550e8400-e29b-41d4-a716-446655440502', '550e8400-e29b-41d4-a716-446655440102', '550e8400-e29b-41d4-a716-446655440402', 500, 500.00, 1, 'active');

-- Sample Supplier Products
INSERT INTO supplier_products (product_id, supplier_id, sku, name, description, base_category, sub_category, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440601', '550e8400-e29b-41d4-a716-446655440201', 'SKU-SUP-001', 'Rice 25kg', 'Premium quality rice', 'Grocery', 'Food', 'active');

-- Sample Supplier Product Offers
INSERT INTO supplier_product_offers (offer_id, supplier_id, product_id, stock_qty, price_per_unit, min_order_qty, status) VALUES
    ('550e8400-e29b-41d4-a716-446655440701', '550e8400-e29b-41d4-a716-446655440201', '550e8400-e29b-41d4-a716-446655440601', 1000, 1500.00, 10, 'active');

-- Sample Orders
INSERT INTO orders (order_id, customer_user_id, seller_id, seller_type, delivery_address_line1, delivery_district, delivery_upazila, delivery_phone, status, total_amount, total_items, payment_status, payment_method) VALUES
    ('550e8400-e29b-41d4-a716-446655440801', '550e8400-e29b-41d4-a716-446655440001', '550e8400-e29b-41d4-a716-446655440101', 'sme', 'House 10, Road 5', 'Dhaka', 'Mirpur', '01711111111', 'pending', 25000.00, 1, 'pending', 'bkash');

-- Sample Order Items
INSERT INTO order_items (order_item_id, order_id, product_id, offer_id, seller_type, quantity, unit_price, line_total) VALUES
    ('550e8400-e29b-41d4-a716-446655440901', '550e8400-e29b-41d4-a716-446655440801', '550e8400-e29b-41d4-a716-446655440401', '550e8400-e29b-41d4-a716-446655440501', 'sme', 1, 25000.00, 25000.00);

-- Sample Reviews
INSERT INTO sme_product_reviews (review_id, product_id, sme_id, user_id, rating, comment, sentiment_label) VALUES
    ('550e8400-e29b-41d4-a716-446655440a01', '550e8400-e29b-41d4-a716-446655440401', '550e8400-e29b-41d4-a716-446655440101', '550e8400-e29b-41d4-a716-446655440002', 5, 'Excellent product!', 'positive');

-- Sample Notifications
INSERT INTO notifications (notification_id, user_id, type, title, message) VALUES
    ('550e8400-e29b-41d4-a716-446655440b01', '550e8400-e29b-41d4-a716-446655440001', 'order', 'Order Placed', 'Your order has been placed successfully');

SELECT 'Seed data inserted successfully!' AS status;
