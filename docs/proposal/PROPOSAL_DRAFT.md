# Project Proposal: LaundryTrack — Laundry Management and Order Tracking System
**Student:** Uwase Honorine | **Student ID:** 20252SEN390 | **Course:** INSY 8311 — Database Development with PL/SQL | **Group:** B

## 1. Background and problem statement
Small laundry businesses may manage customer orders using handwritten tickets and manual payment records. This can lead to misplaced tickets, difficulty identifying garment status, price disputes, incomplete payment records, and accidental release of unpaid orders. Manual records can also make daily income and pending-order reporting difficult.

## 2. Proposed solution
LaundryTrack will be an Oracle Database and PL/SQL application that stores customers, services, orders, order items, payments, status changes, and collections. It will calculate totals and balances, track orders from drop-off to collection, and provide daily income, pending-order, and unpaid-balance reports.

## 3. Aim and objectives
Aim: improve order traceability, payment control, and operational reporting. Objectives: (1) store structured customer/service/order/item/payment/collection records; (2) support full and partial payments; (3) track order status; (4) block collection unless READY and fully paid; (5) maintain history and generate reports.

## 4. Research and justification
Existing laundry research and products already describe order tracking, payment records, and reporting. LaundryTrack will not claim these general features as novel. Its focused contribution is database-level payment and collection controls, status history, and reporting implemented through Oracle PL/SQL.

## 5. Data collection
The project plans to request permission from a Kigali laundry business to use anonymized operational records, targeting 300+ orders if available and authorized. The dataset has NOT yet been collected. If access is unavailable, use an approved interview/observation alternative and clearly labelled synthetic test records.

## 6. Implementation and innovation
Use relational tables and PL/SQL procedures, functions, cursors, exceptions, constraints, and triggers. Oracle APEX is the proposed interface, subject to confirming availability/configuration in the target Oracle environment. The interface must connect to the real database and PL/SQL logic, not static mock-ups.

## 7. Expected outcomes and scope
A working prototype to register orders, record payments, calculate balances, track progress, block invalid collections, and generate reports. Initial scope is one laundry business. Online payments, automated notifications, delivery routing, and multi-branch operations are future enhancements.

