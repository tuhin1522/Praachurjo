import { pool } from "./connect_db.js";
import express from "express";
import cors from "cors";
import session from "express-session";

const app = express();

app.use(cors({
    origin: "http://localhost:5173", // your React frontend
    credentials: true                 // allow cookies
}));
app.use(express.json());
app.use(session({
    secret: 'mySecretKey',
    resave: false,
    saveUninitialized: true,
    cookie: { maxAge: 24 * 60 * 60 * 1000, sameSite: "lax", secure: false,httpOnly: true } // 1 day
}));

app.get("/", (req, res) => {
    res.json({user: req.session.user});
});

app.get('/logout', (req, res) => {
    req.session.destroy((err) => {
        if (err) {
            console.error('Error destroying session:', err);
            return res.status(500).json({ error: 'Error destroying session' });
        }
        res.clearCookie('connect.sid');
        res.json({ message: 'Logged out successfully' });
    });
});

app.post("/customers/signup", async (req, res) => {
    const { fname, username, email, password, phone, address } = req.body;
    if (!email || !password) {
        return res.status(400).json({ error: "Email and password required" });
    }
    const sql = "INSERT INTO users (user_id, name, phone, email, location, password, status, created_at) VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, 'active', now()) RETURNING user_id";
    try {
        const result = await pool.query(sql, [fname, phone, email, address, password]);
        res.json({ message: "User added successfully", id: result.rows[0].user_id });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post("/sme/signup", async (req, res) => {
    const { fullName, phone, email, location, password, storeName, tradeLicense, category, productCategory, ageYears, image } = req.body;
    
    if (!fullName || !email || !password || !storeName || !tradeLicense) {
        return res.status(400).json({ error: "Required fields: fullName, email, password, storeName, tradeLicense" });
    }

    const client = await pool.connect();
    
    try {
        await client.query('BEGIN');
        
        // 1. Create user in users table
        const userSql = "INSERT INTO users (user_id, name, phone, email, location, password, status, created_at) VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, 'active', now()) RETURNING user_id";
        const userResult = await client.query(userSql, [fullName, phone, email, location, password]);
        const userId = userResult.rows[0].user_id;
        
        // 2. Create SME in smes table
        const smeSql = `INSERT INTO smes (sme_id, owner_user_id, name, trade_license, category, product_category_required, age_years, rating, image, email_status, admin_verification_status, created_at) 
                        VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, $6, 0.0, $7, 'PENDING', 'PENDING', now()) RETURNING sme_id`;
        const smeResult = await client.query(smeSql, [userId, storeName, tradeLicense, category, productCategory, ageYears || 0, image]);
        
        await client.query('COMMIT');
        
        res.json({ 
            message: "SME account created successfully. Pending admin approval.", 
            userId: userId,
            smeId: smeResult.rows[0].sme_id
        });
    } catch (err) {
        await client.query('ROLLBACK');
        console.error("SME signup error:", err);
        res.status(500).json({ error: err.message });
    } finally {
        client.release();
    }
});

app.post("/customers/login", async (req, res) => {
    const { email, password } = req.body;
    if (!email || !password) return res.status(400).json({ error: "Email and password required" });

    const sql = "SELECT user_id, name, email FROM users WHERE email = $1 AND password = $2";
    try {
        const results = await pool.query(sql, [email, password]);
        if (results.rows.length === 0){
            return res.status(401).json({ error: "Invalid email or password" });
        }
        req.session.user = results.rows[0].name;
        req.session.userId = results.rows[0].user_id;
        res.json({ message: "Login successful", user: req.session.user });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post("/admin/login", async (req, res) => {
    const { email, password } = req.body;
    if (!email || !password) return res.status(400).json({ error: "Email and password required" });

    const sql = "SELECT user_id, name, email FROM users WHERE email = $1 AND password = $2 AND status = 'admin'";
    try {
        const results = await pool.query(sql, [email, password]);
        if (results.rows.length === 0){
            return res.status(401).json({ error: "Invalid email or password" });
        }
        req.session.username = results.rows[0].name;
        req.session.userId = results.rows[0].user_id;
        res.json({ message: "Login successful", user: req.session.username });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post("/sme/login", async (req, res) => {
    const { email, password } = req.body;
    if (!email || !password) return res.status(400).json({ error: "Email and password required" });

    const sql = `SELECT u.user_id, u.name, u.email, s.sme_id, s.name as sme_name, s.admin_verification_status, s.email_status 
                 FROM users u
                 INNER JOIN smes s ON u.user_id = s.owner_user_id
                 WHERE u.email = $1 AND u.password = $2`;
    try {
        const results = await pool.query(sql, [email, password]);
        if (results.rows.length === 0){
            return res.status(401).json({ error: "Invalid email or password" });
        }
        
        const smeData = results.rows[0];
        
        if (smeData.admin_verification_status === 'REJECTED') {
            return res.status(403).json({ error: "Your SME account has been rejected by admin" });
        }
        
        if (smeData.admin_verification_status === 'PENDING') {
            return res.status(403).json({ error: "Your SME account is pending admin approval" });
        }
        
        req.session.user = smeData.name;
        req.session.userId = smeData.user_id;
        req.session.smeId = smeData.sme_id;
        req.session.smeName = smeData.sme_name;
        req.session.userType = 'sme';
        
        res.json({ 
            message: "Login successful", 
            user: req.session.user,
            smeId: smeData.sme_id,
            smeName: smeData.sme_name
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post("/supplier/signup", async (req, res) => {
    const { fullName, phone, email, location, password, contactPerson, tradeLicense, category, productCategory, ageYears, image } = req.body;
    
    if (!fullName || !email || !password || !contactPerson || !tradeLicense) {
        return res.status(400).json({ error: "Required fields: fullName, email, password, contactPerson, tradeLicense" });
    }

    const client = await pool.connect();
    
    try {
        await client.query('BEGIN');
        
        // 1. Create user in users table
        const userSql = "INSERT INTO users (user_id, name, phone, email, location, password, status, created_at) VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, 'active', now()) RETURNING user_id";
        const userResult = await client.query(userSql, [fullName, phone, email, location, password]);
        const userId = userResult.rows[0].user_id;
        
        // 2. Create Supplier in suppliers table
        const supplierSql = `INSERT INTO suppliers (supplier_id, user_id, contact_person, verification_status, trade_license, category, product_category_required, age_years, image, rating, email_status, admin_verification_status, created_at) 
                        VALUES (gen_random_uuid(), $1, $2, 'PENDING', $3, $4, $5, $6, $7, 0.0, 'PENDING', 'PENDING', now()) RETURNING supplier_id`;
        const supplierResult = await client.query(supplierSql, [userId, contactPerson, tradeLicense, category, productCategory, ageYears || 0, image]);
        
        await client.query('COMMIT');
        
        res.json({ 
            message: "Supplier account created successfully. Pending admin approval.", 
            userId: userId,
            supplierId: supplierResult.rows[0].supplier_id
        });
    } catch (err) {
        await client.query('ROLLBACK');
        console.error("Supplier signup error:", err);
        res.status(500).json({ error: err.message });
    } finally {
        client.release();
    }
});

app.post("/supplier/login", async (req, res) => {
    const { email, password } = req.body;
    if (!email || !password) return res.status(400).json({ error: "Email and password required" });

    const sql = `SELECT u.user_id, u.name, u.email, s.supplier_id, s.contact_person, s.admin_verification_status, s.email_status 
                 FROM users u
                 INNER JOIN suppliers s ON u.user_id = s.user_id
                 WHERE u.email = $1 AND u.password = $2`;
    try {
        const results = await pool.query(sql, [email, password]);
        if (results.rows.length === 0){
            return res.status(401).json({ error: "Invalid email or password" });
        }
        
        const supplierData = results.rows[0];
        
        if (supplierData.admin_verification_status === 'REJECTED') {
            return res.status(403).json({ error: "Your Supplier account has been rejected by admin" });
        }
        
        if (supplierData.admin_verification_status === 'PENDING') {
            return res.status(403).json({ error: "Your Supplier account is pending admin approval" });
        }
        
        req.session.user = supplierData.name;
        req.session.userId = supplierData.user_id;
        req.session.supplierId = supplierData.supplier_id;
        req.session.contactPerson = supplierData.contact_person;
        req.session.userType = 'supplier';
        
        res.json({ 
            message: "Login successful", 
            user: req.session.user,
            supplierId: supplierData.supplier_id,
            contactPerson: supplierData.contact_person
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/products", async (req, res) => {
    const sql = `
        SELECT product_id, sme_id as seller_id, 'SME' as seller_type, name, base_category, sub_category, status, created_at
        FROM sme_products
        UNION ALL
        SELECT product_id, supplier_id as seller_id, 'SUPPLIER' as seller_type, name, base_category, sub_category, status, created_at
        FROM supplier_products
        ORDER BY created_at DESC
    `;
    try {
        const results = await pool.query(sql);
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/products/:id", async (req, res) => {
    const id = req.params.id;
    const sql = `
        SELECT product_id, sme_id as seller_id, 'SME' as seller_type, sku, name, base_category, sub_category, status, created_at
        FROM sme_products WHERE product_id = $1
        UNION ALL
        SELECT product_id, supplier_id as seller_id, 'SUPPLIER' as seller_type, sku, name, base_category, sub_category, status, created_at
        FROM supplier_products WHERE product_id = $1
    `;
    try {
        const results = await pool.query(sql, [id]);
        if (results.rows.length === 0){
            return res.status(404).json({ error: "No Products Found" });
        }
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});
app.get("/products/:id/seller", async (req, res) => {
    const id = req.params.id;
    const sql = `
        SELECT p.product_id, p.name as product_name, s.sme_id as seller_id, s.name as seller_name, 
               u.email, u.phone, 'SME' as seller_type
        FROM sme_products p 
        INNER JOIN smes s ON p.sme_id = s.sme_id
        INNER JOIN users u ON s.owner_user_id = u.user_id
        WHERE p.product_id = $1
        UNION ALL
        SELECT p.product_id, p.name as product_name, s.supplier_id as seller_id, s.contact_person as seller_name,
               u.email, u.phone, 'SUPPLIER' as seller_type
        FROM supplier_products p 
        INNER JOIN suppliers s ON p.supplier_id = s.supplier_id
        INNER JOIN users u ON s.user_id = u.user_id
        WHERE p.product_id = $1
    `;
    try {
        const results = await pool.query(sql, [id]);
        if (results.rows.length === 0){
            return res.status(404).json({ error: "No Products Found" });
        }
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/sellers", async (req, res) => {
    const sql = `
        SELECT s.sme_id as seller_id, s.name, u.email, u.phone, 'SME' as seller_type
        FROM smes s
        INNER JOIN users u ON s.owner_user_id = u.user_id
        WHERE s.admin_verification_status = 'APPROVED'
        UNION ALL
        SELECT s.supplier_id as seller_id, s.contact_person as name, u.email, u.phone, 'SUPPLIER' as seller_type
        FROM suppliers s
        INNER JOIN users u ON s.user_id = u.user_id
        WHERE s.admin_verification_status = 'APPROVED'
    `;
    try {
        const results = await pool.query(sql);
        if (results.rows.length === 0){
            return res.status(404).json({ error: "No Sellers Found" });
        }
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/reviews/:id", async (req, res) => {
    const id = req.params.id;
    const sql = `
        SELECT review_id, product_id, user_id, rating, comment as review_description, 
               sentiment_label as sentiment, created_at,
               CASE 
                   WHEN sentiment_label = 'positive' THEN '#10b981'
                   WHEN sentiment_label = 'negative' THEN '#ef4444'
                   ELSE '#6b7280'
               END as sentiment_color,
               CASE 
                   WHEN sentiment_label = 'positive' THEN 'text-green-600'
                   WHEN sentiment_label = 'negative' THEN 'text-red-600'
                   ELSE 'text-gray-600'
               END as text_color
        FROM sme_product_reviews 
        WHERE product_id = $1
        UNION ALL
        SELECT review_id, product_id, user_id, rating, comment as review_description,
               sentiment_label as sentiment, created_at,
               CASE 
                   WHEN sentiment_label = 'positive' THEN '#10b981'
                   WHEN sentiment_label = 'negative' THEN '#ef4444'
                   ELSE '#6b7280'
               END as sentiment_color,
               CASE 
                   WHEN sentiment_label = 'positive' THEN 'text-green-600'
                   WHEN sentiment_label = 'negative' THEN 'text-red-600'
                   ELSE 'text-gray-600'
               END as text_color
        FROM supplier_product_reviews 
        WHERE product_id = $1
        ORDER BY created_at DESC
    `;
    try {
        const results = await pool.query(sql, [id]);
        
        if (results.rows.length === 0) {
            return res.json({ 
                success: true,
                message: "No reviews found", 
                reviews: [],
                stats: {
                    total: 0,
                    positive: 0,
                    negative: 0,
                    overallRating: 0,
                    percentage: 0
                }
            });
        }
        
        // Calculate overall statistics
        const positive = results.rows.filter(r => r.sentiment === 'positive').length;
        const negative = results.rows.filter(r => r.sentiment === 'negative').length;
        const total = results.rows.length;
        const percentage = total > 0 ? (positive / total) * 100 : 0;
        
        // Convert percentage to 1-5 rating scale
        const overallRating = Math.round((percentage / 100) * 5 * 10) / 10; // Round to 1 decimal
        
        res.json({
            success: true,
            message: `Found ${total} reviews`,
            reviews: results.rows,
            stats: {
                total: total,
                positive: positive,
                negative: negative,
                overallRating: overallRating,
                percentage: Math.round(percentage)
            }
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post("/update", async (req, res) => {
    const { status, id } = req.body;

    const sql = "UPDATE orders SET status = $1 WHERE order_id = $2";
    try {
        await pool.query(sql, [status, id]);
        res.json({ message: "Status Updated Successfully" });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/carts", async (req, res) => {
    const sql = `
        SELECT o.order_id, o.customer_user_id, o.seller_id, o.seller_type, 
               o.delivery_address_line1, o.delivery_phone, o.status, 
               o.total_amount, o.payment_status, o.payment_method, o.created_at,
               json_agg(json_build_object(
                   'order_item_id', oi.order_item_id,
                   'product_id', oi.product_id,
                   'quantity', oi.quantity,
                   'unit_price', oi.unit_price,
                   'total_price', oi.total_price
               )) as items
        FROM orders o
        LEFT JOIN order_items oi ON o.order_id = oi.order_id
        GROUP BY o.order_id
        ORDER BY o.created_at DESC
    `;
    try {
        const results = await pool.query(sql);
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/products/category/:id", async (req, res) => {
    const category = req.params.id;
    const sql = `
        SELECT product_id, sme_id as seller_id, 'SME' as seller_type, name, base_category, sub_category, status, created_at
        FROM sme_products WHERE base_category = $1 OR sub_category = $1
        UNION ALL
        SELECT product_id, supplier_id as seller_id, 'SUPPLIER' as seller_type, name, base_category, sub_category, status, created_at
        FROM supplier_products WHERE base_category = $1 OR sub_category = $1
        ORDER BY created_at DESC
    `;
    try {
        const results = await pool.query(sql, [category]);
        if (results.rows.length === 0){
            return res.status(404).json({ error: "No Products Found" });
        }
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/search/:srch", async (req, res) => {
    const srch = req.params.srch;
    const sql = `
        SELECT product_id, sme_id as seller_id, 'SME' as seller_type, name, base_category, sub_category, status, created_at
        FROM sme_products WHERE name ILIKE $1
        UNION ALL
        SELECT product_id, supplier_id as seller_id, 'SUPPLIER' as seller_type, name, base_category, sub_category, status, created_at
        FROM supplier_products WHERE name ILIKE $1
        ORDER BY created_at DESC
    `;
    try {
        const results = await pool.query(sql, [`%${srch}%`]);
        if (results.rows.length === 0){
            return res.status(404).json({ error: "No Products Found" });
        }
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.get("/:user/track", async (req, res) => {
    const user = req.params.user;
    const sql = `
        SELECT o.order_id, o.seller_id, o.seller_type, o.delivery_address_line1, 
               o.delivery_phone, o.status, o.total_amount, o.payment_status, 
               o.payment_method, o.created_at,
               json_agg(json_build_object(
                   'order_item_id', oi.order_item_id,
                   'product_id', oi.product_id,
                   'quantity', oi.quantity,
                   'unit_price', oi.unit_price,
                   'total_price', oi.total_price
               )) as items
        FROM orders o
        LEFT JOIN order_items oi ON o.order_id = oi.order_id
        INNER JOIN users u ON o.customer_user_id = u.user_id
        WHERE u.name = $1 OR u.email = $1
        GROUP BY o.order_id
        ORDER BY o.created_at DESC
    `;
    try {
        const results = await pool.query(sql, [user]);
        if (results.rows.length === 0){
            return res.status(404).json({ error: "No Orders Found" });
        }
        res.json(results.rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post("/review/:id/add", async (req, res) => {
    const productId = req.params.id;
    const { user, star, review, date } = req.body;
    if (!user || !star || !review || !date) {
        return res.status(400).json({ error: "User, star, review, and date are required" });
    }

    try {
        // Get user_id from username or email
        const userQuery = "SELECT user_id FROM users WHERE name = $1 OR email = $1";
        const userResult = await pool.query(userQuery, [user]);
        
        if (userResult.rows.length === 0) {
            return res.status(404).json({ error: "User not found" });
        }
        
        const userId = userResult.rows[0].user_id;
        
        // Check if product is from SME or Supplier
        const productQuery = `
            SELECT sme_id as seller_id, 'SME' as seller_type FROM sme_products WHERE product_id = $1
            UNION ALL
            SELECT supplier_id as seller_id, 'SUPPLIER' as seller_type FROM supplier_products WHERE product_id = $1
        `;
        const productResult = await pool.query(productQuery, [productId]);
        
        if (productResult.rows.length === 0) {
            return res.status(404).json({ error: "Product not found" });
        }
        
        const { seller_id, seller_type } = productResult.rows[0];
        
        // Call sentiment analysis API
        let sentimentData = {
            sentiment: 'positive',
            confidence: 50.0,
            color: '#10b981',
            text_color: 'text-green-600'
        };

        try {
            const sentimentResponse = await fetch("http://localhost:8000/api/analyze-sentiment", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ text: review })
            });

            if (sentimentResponse.ok) {
                const sentimentResult = await sentimentResponse.json();
                if (sentimentResult.success) {
                    sentimentData = sentimentResult.analysis;
                }
            } else {
                console.warn("Sentiment analysis failed, using default positive sentiment");
            }
        } catch (error) {
            console.warn("Sentiment analysis API unavailable, using default sentiment");
        }

        // Insert review based on seller_type
        let sql;
        if (seller_type === 'SME') {
            sql = `INSERT INTO sme_product_reviews 
                   (review_id, product_id, sme_id, user_id, rating, comment, sentiment_label, created_at) 
                   VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, $6, now()) RETURNING review_id`;
        } else {
            sql = `INSERT INTO supplier_product_reviews 
                   (review_id, product_id, supplier_id, user_id, rating, comment, sentiment_label, created_at) 
                   VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, $6, now()) RETURNING review_id`;
        }
        
        const result = await pool.query(sql, [
            productId,
            seller_id,
            userId,
            star,
            review,
            sentimentData.sentiment
        ]);
        
        res.json({ 
            message: "Review added successfully with sentiment analysis",
            reviewId: result.rows[0].review_id,
            sentiment: sentimentData
        });

    } catch (error) {
        console.error("Error in review processing:", error);
        res.status(500).json({ error: error.message });
    }
});

app.post("/cart/add", async (req, res) => {
    const { user, cart, cartCounts } = req.body;
    console.log(cart);
    if (!user || !cart || !cartCounts) {
        return res.status(400).json({ error: "User, cart, and cartCounts are required" });
    }
    
    try {
        // Get user_id from username or email
        const userQuery = "SELECT user_id FROM users WHERE name = $1 OR email = $1";
        const userResult = await pool.query(userQuery, [user]);
        
        if (userResult.rows.length === 0) {
            return res.status(404).json({ error: "User not found" });
        }
        
        const userId = userResult.rows[0].user_id;
        
        // Process each cart item
        for (let index = 0; index < cart.length; index++) {
            if (cartCounts[index] === 0) continue;
            
            const item = cart[index];
            
            // Get product and seller info
            const productQuery = `
                SELECT product_id, sme_id as seller_id, 'SME' as seller_type 
                FROM sme_products WHERE product_id = $1
                UNION ALL
                SELECT product_id, supplier_id as seller_id, 'SUPPLIER' as seller_type 
                FROM supplier_products WHERE product_id = $1
            `;
            const productResult = await pool.query(productQuery, [item.id]);
            
            if (productResult.rows.length === 0) continue;
            
            const { seller_id, seller_type } = productResult.rows[0];
            
            // Get offer price (simplified - assumes latest offer)
            const offerQuery = seller_type === 'SME' 
                ? "SELECT offer_id, price_per_unit FROM sme_product_offers WHERE product_id = $1 AND status = 'active' ORDER BY created_at DESC LIMIT 1"
                : "SELECT offer_id, price_per_unit FROM supplier_product_offers WHERE product_id = $1 AND status = 'active' ORDER BY created_at DESC LIMIT 1";
            
            const offerResult = await pool.query(offerQuery, [item.id]);
            
            if (offerResult.rows.length === 0) {
                console.warn(`No active offer found for product ${item.id}`);
                continue;
            }
            
            const { offer_id, price_per_unit } = offerResult.rows[0];
            const quantity = cartCounts[index];
            const totalPrice = price_per_unit * quantity;
            
            // Create order for this item
            const orderSql = `
                INSERT INTO orders (order_id, customer_user_id, seller_id, seller_type, 
                                    delivery_address_line1, delivery_phone, status, 
                                    total_amount, total_items, payment_status, payment_method, created_at)
                VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, 'PENDING', $6, $7, 'PENDING', $8, now())
                RETURNING order_id
            `;
            
            const orderResult = await pool.query(orderSql, [
                userId,
                seller_id,
                seller_type,
                req.body.address || '',
                req.body.phone || '',
                totalPrice,
                quantity,
                req.body.paymentMethod || 'cash'
            ]);
            
            const orderId = orderResult.rows[0].order_id;
            
            // Create order item
            const itemSql = `
                INSERT INTO order_items (order_item_id, order_id, product_id, offer_id, 
                                         seller_type, quantity, unit_price, total_price)
                VALUES (gen_random_uuid(), $1, $2, $3, $4, $5, $6, $7)
            `;
            
            await pool.query(itemSql, [
                orderId,
                item.id,
                offer_id,
                seller_type,
                quantity,
                price_per_unit,
                totalPrice
            ]);
        }
        
        res.json({ message: "Order placed successfully" });
    } catch (error) {
        console.error("Error adding to cart:", error);
        res.status(500).json({ error: error.message });
    }
});

app.listen(5000, () => {
    console.log('REST API server running on port 5000');
});
