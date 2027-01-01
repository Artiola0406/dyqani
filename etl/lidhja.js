// Lidhja me databazen. Skript administrimi: lidhet si root, si seed.js.
import dotenv from 'dotenv';
import mysql from 'mysql2/promise';

dotenv.config({ quiet: true });

export const lidhu = () =>
  mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT) || 3306,
    user: process.env.SEED_DB_USER || 'root',
    password: process.env.SEED_DB_PASSWORD || '',
  });
