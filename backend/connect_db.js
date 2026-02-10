import pg from 'pg';
const { Pool } = pg;

export const pool = new Pool({
    host: "localhost",
    user: "postgres",
    password: "tuhin1522",
    database: "praachurjo",
    port: 5432
});

// Test the connection
pool.connect((err, client, release) => {
    if (err) {
        console.error('Error connecting to PostgreSQL database:', err.stack);
    } else {
        console.log('Successfully connected to PostgreSQL database');
        release();
    }
});
