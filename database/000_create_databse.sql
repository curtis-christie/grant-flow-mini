/* ======================================================
  GrantFlow Mini
  000_create_database.sql

  Purpose:
  Creates the GrantFlowMini database.
====================================================== */

IF DB_ID('grant_flow') IS NULL
BEGIN
  CREATE DATABASE grant_flow;
END;
GO

USE grant_flow;
GO