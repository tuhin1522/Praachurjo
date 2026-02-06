-- ============================================
-- Common Queries for Praachurjo Database
-- ============================================

-- ====================
-- USER QUERIES
-- ====================

-- Get user profile with role
SELECT 
    u.*,
    CASE 
        WHEN c.user_id IS NOT NULL THEN 'customer'
        WHEN s.owner_user_id IS NOT NULL THEN 'sme'
        WHEN sp.user_id IS NOT NULL THEN 'supplier'
        WHEN r.user_id IS NOT NULL THEN 'rider'
        ELSE 'unknown'
    END AS user_role
FROM users u
LEFT JOIN customers c ON u.user_id = c.user_id
LEFT JOIN smes s ON u.user_id = s.owner_user_id
LEFT JOIN suppliers sp ON u.user_id = sp.user_id
LEFT JOIN riders r ON u.user_id = r.user_id
WHERE u.user_id = 'your-user-id';

-- ====================
-- PRODUCT QUERIES
-- ====================

-- Search products across SME and Supplier
SELECT * FROM all_products
WHERE 
    (name ILIKE '%search_term%' OR description ILIKE '%search_term%')
    AND status = 'active'
ORDER BY created_at DESC
LIMIT 20;

-- Get product with offers (SME)
SELECT 
    p.*,
    o.offer_id,
    o.stock_qty,
    o.price_per_unit,
    o.min_order_qty,
    s.name AS seller_name,
    s.rating AS seller_rating
FROM sme_products p
JOIN sme_product_offers o ON p.product_id = o.product_id
JOIN smes s ON p.sme_id = s.sme_id
WHERE p.product_id = 'your-product-id'
    AND p.status = 'active'
    AND o.status = 'active';

-- Get product with reviews and average rating (SME)
SELECT 
    p.*,
    COUNT(r.review_id) AS review_count,
    AVG(r.rating) AS avg_rating,
    COUNT(CASE WHEN r.sentiment_label = 'positive' THEN 1 END) AS positive_reviews,
    COUNT(CASE WHEN r.sentiment_label = 'negative' THEN 1 END) AS negative_reviews
FROM sme_products p
LEFT JOIN sme_product_reviews r ON p.product_id = r.product_id
WHERE p.product_id = 'your-product-id'
GROUP BY p.product_id;

-- Get products by category
SELECT * FROM all_products
WHERE base_category = 'Electronics'
    AND status = 'active'
ORDER BY created_at DESC;

-- Get low stock products (SME)
SELECT 
    p.product_id,
    p.name,
    p.sku,
    o.stock_qty,
    o.price_per_unit,
    s.name AS sme_name
FROM sme_products p
JOIN sme_product_offers o ON p.product_id = o.product_id
JOIN smes s ON p.sme_id = s.sme_id
WHERE o.stock_qty < 10
    AND p.status = 'active'
ORDER BY o.stock_qty ASC;

-- ====================
-- ORDER QUERIES
-- ====================

-- Get order details with all items
SELECT 
    o.*,
    u.name AS customer_name,
    u.phone AS customer_phone,
    json_agg(
        json_build_object(
            'product_id', oi.product_id,
            'quantity', oi.quantity,
            'unit_price', oi.unit_price,
            'line_total', oi.line_total
        )
    ) AS items
FROM orders o
JOIN users u ON o.customer_user_id = u.user_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_id = 'your-order-id'
GROUP BY o.order_id, u.user_id;

-- Get customer's order history
SELECT 
    o.order_id,
    o.created_at,
    o.status,
    o.total_amount,
    o.total_items,
    o.payment_status,
    CASE 
        WHEN o.seller_type = 'sme' THEN s.name
        WHEN o.seller_type = 'supplier' THEN sp.contact_person
    END AS seller_name
FROM orders o
LEFT JOIN smes s ON o.seller_id = s.sme_id AND o.seller_type = 'sme'
LEFT JOIN suppliers sp ON o.seller_id = sp.supplier_id AND o.seller_type = 'supplier'
WHERE o.customer_user_id = 'your-user-id'
ORDER BY o.created_at DESC;

-- Get seller's orders (SME)
SELECT 
    o.*,
    u.name AS customer_name,
    u.phone AS customer_phone,
    d.status AS delivery_status,
    r.user_id AS rider_user_id
FROM orders o
JOIN users u ON o.customer_user_id = u.user_id
LEFT JOIN deliveries d ON o.order_id = d.order_id
LEFT JOIN riders r ON o.rider_id = r.rider_id
WHERE o.seller_id = 'your-sme-id'
    AND o.seller_type = 'sme'
ORDER BY o.created_at DESC;

-- Get pending orders
SELECT * FROM order_details
WHERE status = 'pending'
ORDER BY created_at ASC;

-- Get orders by date range
SELECT * FROM orders
WHERE created_at BETWEEN '2026-01-01' AND '2026-12-31'
ORDER BY created_at DESC;

-- ====================
-- ANALYTICS QUERIES
-- ====================

-- Sales summary by seller (SME)
SELECT 
    s.sme_id,
    s.name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(o.total_amount) AS total_sales,
    AVG(o.total_amount) AS avg_order_value,
    COUNT(DISTINCT o.customer_user_id) AS unique_customers
FROM smes s
LEFT JOIN orders o ON s.sme_id = o.seller_id AND o.seller_type = 'sme'
WHERE o.status = 'delivered'
    AND o.created_at >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY s.sme_id, s.name
ORDER BY total_sales DESC;

-- Product performance (SME)
SELECT 
    p.product_id,
    p.name,
    COUNT(oi.order_item_id) AS times_ordered,
    SUM(oi.quantity) AS total_quantity_sold,
    SUM(oi.line_total) AS total_revenue,
    AVG(r.rating) AS avg_rating,
    COUNT(r.review_id) AS review_count
FROM sme_products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id AND oi.seller_type = 'sme'
LEFT JOIN sme_product_reviews r ON p.product_id = r.product_id
WHERE p.sme_id = 'your-sme-id'
GROUP BY p.product_id, p.name
ORDER BY total_revenue DESC;

-- Daily sales report
SELECT 
    DATE(created_at) AS sale_date,
    COUNT(order_id) AS order_count,
    SUM(total_amount) AS daily_sales,
    AVG(total_amount) AS avg_order_value
FROM orders
WHERE status = 'delivered'
    AND created_at >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(created_at)
ORDER BY sale_date DESC;

-- Top customers
SELECT 
    u.user_id,
    u.name,
    u.phone,
    COUNT(o.order_id) AS order_count,
    SUM(o.total_amount) AS total_spent,
    MAX(o.created_at) AS last_order_date
FROM users u
JOIN orders o ON u.user_id = o.customer_user_id
WHERE o.status IN ('delivered', 'shipped')
GROUP BY u.user_id, u.name, u.phone
ORDER BY total_spent DESC
LIMIT 10;

-- ====================
-- DELIVERY QUERIES
-- ====================

-- Get rider's active deliveries
SELECT 
    d.*,
    o.order_id,
    o.total_amount,
    o.delivery_address_line1,
    o.delivery_phone,
    u.name AS customer_name
FROM deliveries d
JOIN orders o ON d.order_id = o.order_id
JOIN users u ON o.customer_user_id = u.user_id
WHERE d.rider_id = 'your-rider-id'
    AND d.status IN ('assigned', 'picked_up', 'in_transit')
ORDER BY d.assigned_at ASC;

-- Get pending deliveries by district
SELECT 
    d.dropoff_district,
    COUNT(d.delivery_id) AS pending_count,
    SUM(d.reward_amount) AS total_rewards
FROM deliveries d
WHERE d.status = 'pending'
GROUP BY d.dropoff_district
ORDER BY pending_count DESC;

-- Rider performance
SELECT 
    r.rider_id,
    u.name AS rider_name,
    COUNT(d.delivery_id) AS total_deliveries,
    COUNT(CASE WHEN d.status = 'delivered' THEN 1 END) AS successful_deliveries,
    SUM(d.reward_amount) AS total_earnings,
    AVG(EXTRACT(EPOCH FROM (d.delivered_at - d.picked_up_at))/3600) AS avg_delivery_hours
FROM riders r
JOIN users u ON r.user_id = u.user_id
LEFT JOIN deliveries d ON r.rider_id = d.rider_id
WHERE d.created_at >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY r.rider_id, u.name
ORDER BY successful_deliveries DESC;

-- ====================
-- REVIEW QUERIES
-- ====================

-- Get recent reviews for SME
SELECT 
    r.*,
    u.name AS reviewer_name,
    p.name AS product_name
FROM sme_product_reviews r
JOIN users u ON r.user_id = u.user_id
JOIN sme_products p ON r.product_id = p.product_id
WHERE r.sme_id = 'your-sme-id'
ORDER BY r.created_at DESC
LIMIT 20;

-- Get reviews by sentiment
SELECT 
    sentiment_label,
    COUNT(*) AS count,
    AVG(rating) AS avg_rating
FROM sme_product_reviews
WHERE sme_id = 'your-sme-id'
GROUP BY sentiment_label;

-- ====================
-- NOTIFICATION QUERIES
-- ====================

-- Get unread notifications
SELECT * FROM notifications
WHERE user_id = 'your-user-id'
    AND read = FALSE
ORDER BY created_at DESC;

-- Mark notifications as read
UPDATE notifications
SET read = TRUE
WHERE user_id = 'your-user-id'
    AND notification_id = ANY(ARRAY['id1', 'id2']);

-- ====================
-- INVENTORY QUERIES
-- ====================

-- Stock availability check (SME)
SELECT 
    p.product_id,
    p.name,
    o.offer_id,
    o.stock_qty,
    o.price_per_unit,
    CASE 
        WHEN o.stock_qty = 0 THEN 'Out of Stock'
        WHEN o.stock_qty < 10 THEN 'Low Stock'
        ELSE 'In Stock'
    END AS stock_status
FROM sme_products p
JOIN sme_product_offers o ON p.product_id = o.product_id
WHERE p.sme_id = 'your-sme-id'
    AND p.status = 'active'
ORDER BY o.stock_qty ASC;

-- Update stock after order
UPDATE sme_product_offers
SET 
    stock_qty = stock_qty - 5,
    updated_at = CURRENT_TIMESTAMP
WHERE offer_id = 'your-offer-id'
    AND stock_qty >= 5;
