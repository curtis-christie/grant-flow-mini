/* ======================================================
  GrantFlow Mini API
  db.js

  Purpose:
  Creates and reuses a SQL Server connection pool.
====================================================== */

const sql = require("mssql");
require("dotenv").config();

const dbConfig = {
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  server: process.env.DB_SERVER,
  database: process.env.DB_DATABASE,
  options: {
    encrypt: process.env.DB_ENCRYPT === "true",
    trustServerCertificate:
      process.env.DB_TRUST_SERVER_CERTIFICATE === "true",
  },
  connectionTimeout: 30000,
  requestTimeout: 30000,
};

if (process.env.DB_INSTANCE && process.env.DB_INSTANCE.trim() !== "") {
  dbConfig.options.instanceName = process.env.DB_INSTANCE;
}

if (process.env.DB_PORT && process.env.DB_PORT.trim() !== "") {
  dbConfig.port = Number(process.env.DB_PORT);
}

let poolPromise = null;

function getPool() {
  if (!poolPromise) {
    poolPromise = sql.connect(dbConfig);
  }

  return poolPromise;
}

module.exports = {
  sql,
  getPool,
};
