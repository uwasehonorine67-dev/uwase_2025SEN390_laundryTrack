# data/ folder

The Phase IV load uses the synthetic 550-row local copy documented in
`dataset_card.md`. The raw CSV is retained unchanged in
`raw/`; Oracle staging and cleaning scripts create the database-ready data.

## Files

| File | Purpose |
|---|---|
| `README.md` | This guide to the folder |
| `data_source.md` | Source, licence, privacy, and load notes |
| `dataset_card.md` | Dataset source, licence, grain, privacy, and quality audit |
| `raw/LaundryTrack_data_raw_mr_klean_laundry_raw.csv` | Anonymized source CSV loaded to Oracle staging |
| `data_collection_template.csv` | Optional template for future owner-collected data |
| `sample_data.csv` | 10 **made-up** rows for format demonstration only; not included in the Phase IV load |

## Column guide

| Column | Meaning | Example |
|---|---|---|
| order_id | Unique code for the order | O0001 |
| order_date | Date the clothes were dropped off (YYYY-MM-DD) | 2026-10-05 |
| customer_code | Coded customer, never a real name or phone | C001 |
| service_type | Wash, Iron or Wash+Iron | Wash+Iron |
| item_type | Kind of clothing | Shirt |
| quantity | Number of items of that type | 4 |
| unit_price_rwf | Price per item in RWF | 500 |
| line_total_rwf | quantity x unit_price_rwf | 2000 |
| payment_method | Cash or Mobile money | Cash |
| payment_status | Paid or Unpaid | Paid |
| order_status | Received, In Progress, Ready or Collected | Collected |
| pickup_date | Date the order was collected (empty if not yet) | 2026-10-07 |

The imported dataset has one order/service record per row. The schema stores
order headers in `ORDERS` and service details in `ORDER_ITEMS`, so future
multi-service orders can use multiple lines with the same order ID.

## Rules

1. Never write real customer names, phone numbers or addresses. Use codes (C001, C002, ...).
2. Use the date format YYYY-MM-DD.
3. Keep the source export unchanged and document every transformation in the
   Phase IV cleaning script.
4. Do not mix the made-up sample rows with the real data.


