# knownAt real-data replication

Date: 2026-12-17
Dataset: UCI Online Retail, real transactions
(https://archive.ics.uci.edu/dataset/352/online+retail)

## Setup

- Real events: 397,884 transactions, 4,338 customers
- event_time: real InvoiceDate
- known_time: event_time plus a reporting delay modelled from the
  paper delay mix (0/1/3/7/14 days, probabilities .5/.2/.15/.1/.05).
  The dataset has no ingestion timestamp, so delays are modelled and
  labelled as such. This tests the effect on a real event distribution.
- Spine: 2,000 prediction rows, random customers and times
- Features: 30-day total spend and transaction count

## Results (measured)

- Rows changed by dual-clock filtering: 8.2%
- Mean 30-day total: dual-clock 150.70, event-time-only 158.73
- Mean 30-day count: dual-clock 6.78, event-time-only 7.25

Event-time-only filtering inflates the average 30-day spend feature by
about 5.3% on this real distribution, because late-arriving rows are
counted before they could have been known.

Script: research/real-data-replication.py in
https://github.com/umeshtharukaofficial/knownAt
Paper: https://doi.org/10.5281/zenodo.24012991

## LinkedIn post draft

Your point-in-time join is leaking.

I tested it on real data: 397,884 real retail transactions, 4,338
customers. Event-time-only filtering inflated the average 30-day spend
feature from 150.70 to 158.73 - about 5.3% - by counting
late-arriving rows before they could have been known. 8.2% of
prediction rows changed under dual-clock filtering.

knownAt fixes this with two clocks: event time and known time. A row
only counts if it happened before prediction time AND was known by
then.

R and Python, open source: https://github.com/umeshtharukaofficial/knownAt
pip install knownat
Paper: https://doi.org/10.5281/zenodo.24012991

#MachineLearning #MLOps #DataScience #FeatureEngineering
