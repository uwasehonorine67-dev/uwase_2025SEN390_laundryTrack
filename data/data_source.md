# LaundryTrack data source

The Phase IV dataset is the synthetic **Mr Klean Laundry Business Analytics
Dataset**, published on Kaggle:

`https://www.kaggle.com/datasets/uzedkitchen/mr-klean-laundry-business-analytics-dataset`

The source file is `data/raw/LaundryTrack_data_raw_mr_klean_laundry_raw.csv`.
Kaggle identifies the license as CC BY 4.0 and describes the published dataset
as synthetic with 1,000 records. The local project CSV contains 550 rows; the
dataset card records this discrepancy, the local file size, and raw quality
notes. Confirm and document why the local row count differs before submission:
`data/dataset_card.md`.

The project loads this CSV unchanged into the text-only Oracle staging table,
then performs documented cleaning and normalization. The publisher describes
the data as synthetic; no credentials or private contact data belong in the
repository.
