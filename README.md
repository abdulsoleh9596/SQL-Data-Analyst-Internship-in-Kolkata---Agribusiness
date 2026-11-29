# Agribusiness SQL Data Analytics & Performance Reporting

[![SQL](https://img.shields.io/badge/Language-PostgreSQL%20%2F%20SQL-336791.svg)](https://www.postgresql.org/)
[![Python](https://img.shields.io/badge/Python-3.10%2B-blue.svg)](https://www.python.org/)
[![Domain](https://img.shields.io/badge/Domain-Agribusiness%20Analytics-2e7d32.svg)]()

## Project Overview
This repository contains the complete SQL data engineering, relational modeling, operational performance diagnostics, and executive reporting pipeline developed during the **SQL Data Analyst Internship (Agribusiness — Kolkata)**. 

The project simulates an end-to-end agricultural analytics workflow for **Bengal Agro-Harvest Networks (BAHN)** across major agricultural districts in West Bengal (Hooghly, Nadia, Purba Bardhaman, and Murshidabad), combining public crop production records (OGD India) with normalized farm-to-market operational datasets.

---

## Repository Structure

```text
├── README.md                          # Project documentation and execution guide
├── requirements.txt                   # Python & database connector dependencies
├── week1_data_cleaning.sql            # Bronze-to-Silver ingestion, profiling, deduplication & unit standardization
├── week2_schema_and_queries.sql       # 3NF relational schema (DDL), indexes & business retrieval queries
├── week3_performance_analysis.sql     # Multi-CTE KPI engine: yield/acre, unit cost, margins & YoY trends
└── week4_executive_reporting.sql      # Stakeholder portfolio rollups, expense splits & MSP compliance alerts
