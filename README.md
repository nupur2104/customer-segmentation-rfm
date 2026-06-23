# Customer Segmentation & RFM Analysis — UK E-commerce

**Author:** Nupur Negi  
**Tools:** Python, pandas, NumPy, scikit-learn, matplotlib, seaborn, BigQuery SQL  
**Context:** MSc Business Analytics, Queen's University Belfast (2024)

---

## What this project does

Segments 9,825 customers from a UK e-commerce retailer using RFM (Recency, Frequency, Monetary) scoring and K-means clustering to identify actionable customer groups for targeted marketing.

## The question it answers

> Which customers are your most valuable, which are at risk of churning, and what should you do differently for each group?

## Key findings

- **Champions (highest RFM score)** account for a disproportionate share of total revenue despite representing a small share of the customer base — classic Pareto pattern.
- **At Risk segment** (high past frequency, low recent activity) is the highest-ROI win-back target: purchase propensity is established, recency is the only barrier.
- **K-means clustering (k=4)** confirmed by elbow method and silhouette score; clusters map cleanly onto High Value, Frequent Buyers, Lapsed and Mid-Tier behavioural profiles.

## Methodology

1. Data cleaning — remove cancellations, nulls, invalid prices/quantities
2. RFM metric calculation — recency (days since last purchase), frequency (distinct invoices), monetary (total spend)
3. Sextile scoring — each dimension scored 1–6 using quantile bins
4. Composite RFM score — weighted (R: 40%, F: 35%, M: 25%)
5. Segment labelling — rule-based assignment from score thresholds
6. K-means clustering — StandardScaler + KMeans on R/F/M, k=4
7. Campaign recommendations — segment-level action plan

## Repository structure

```
customer-segmentation-rfm/
├── notebooks/
│   └── rfm_segmentation.ipynb     # Full analysis with outputs
├── sql/
│   └── rfm_bigquery.sql           # BigQuery implementation of RFM pipeline
├── outputs/
│   ├── rfm_segment_distribution.png
│   └── kmeans_elbow_silhouette.png
└── README.md
```

## How to reproduce

1. Download the UCI Online Retail dataset: https://archive.ics.uci.edu/dataset/352/online+retail
2. Place `Online Retail.xlsx` in `data/`
3. Run `notebooks/rfm_segmentation.ipynb` in Jupyter

The notebook as committed uses a simulated dataset that reproduces the structure and findings of the original MSc analysis. The BigQuery SQL in `sql/rfm_bigquery.sql` is written for the full dataset loaded to a BigQuery table.

## Dataset

UCI Online Retail Dataset — 541,909 transactions, UK-based retailer, Dec 2010 – Dec 2011.  
Source: https://archive.ics.uci.edu/dataset/352/online+retail
