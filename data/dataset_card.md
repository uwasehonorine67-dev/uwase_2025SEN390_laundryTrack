# Dataset Card: Mr Klean Laundry Business Analytics Dataset

## 1. Dataset Metadata
* **Source Link:** https://www.kaggle.com/datasets/uzedkitchen/mr-klean-laundry-business-analytics-dataset
* **Licence:** CC BY 4.0 (Attribution 4.0 International); attribute the dataset creator, Uzoma Uchegbu.
* **Format:** CSV (Comma-Separated Values, UTF-8)
* **Local project file:** 70,767 bytes (about 69.1 KiB), 550 data rows × 14 columns.
* **Source listing:** Kaggle currently describes the dataset as synthetic and containing 1,000 records. The local CSV has 550 rows; verify which source version or selection produced this difference and document it before submission.
* **Date Collected / Downloaded:** 2026-11-17
* **Unit of Observation (What one record represents):** One record represents a single synthetic customer laundry order transaction, including customer fields, service category, item/weight quantities, order/pickup timestamps, payment method, and financial figures (revenue and total expense in RWF).
* **Data type and privacy:** Kaggle describes the source as synthetic. Do not describe this as real customer data. The local file uses placeholder-style customer names (e.g., `Customer_101`); verify the whole file contains no personal data before publication.

## 2. Raw Data Quality Audit (Unmodified Inspection)
*Per Phase II instructions, no values have been altered or cleaned in `data/raw/`. Cleaning will occur in Phase IV.*

* **Total Records:** 550 rows (Meets $\ge 500$ minimum requirement)
* **Duplicate Rows:** 0 exact duplicate rows
* **Missing / Null Values:**
  * `PickupDate`: 57 missing/blank values (confirmed by the Phase IV staging query; orders remain in `ORDERS` without a `COLLECTIONS` row)
  * `CustomerType`: 1 missing value
  * `PaymentMethod`: 1 missing value
* **Formatting & Data Type Inconsistencies:**
  * **Currency / Numeric Fields Stored as Text:** `Revenue` contains comma separators as strings, and 5 rows contain text noise (`"ERROR"`).
  * **Inconsistent Category Spellings:** `ServiceType` contains spelling variants (`"Wash & Fold"` vs `"Wash and Fold"`, `"Dry Cleaning"` vs `"Dry Clean"`).
  * **Missing / Blank Fields:** Blank strings present in optional metadata fields.

## 3. Phase IV database load
* SQL*Loader loaded all 550 rows into `RAW_LAUNDRY_ORDERS_STG`; 0 rows were rejected.
* Dates range from 2026-01-01 through 2026-10-27.
* Phase IV cleaning and normalized-row counts are recorded in `screenshots/phase4_cleaning.txt` and `screenshots/phase4_validation.txt`.
