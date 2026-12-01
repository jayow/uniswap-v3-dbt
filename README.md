# Uniswap V3 swaps in dbt

A daily dbt pipeline on BigQuery that turns raw Ethereum event logs into clean swap data for the Uniswap V3 USDC/WETH 0.05% pool (`0x88e6a0c2ddd26feeb64f039a2c41296fcb3f5640`).

![daily dbt run](https://github.com/jayow/uniswap-v3-dbt/actions/workflows/daily.yml/badge.svg)

## Lineage

```
bigquery-public-data.crypto_ethereum.logs   (source)
        |
stg_uniswap_v3__swaps   (table)         dim_pools   (seed)
        |                                   |
        +------------- fct_swaps -----------+   (incremental)
                           |
                     agg_daily_pool   (table)
```

| Model | Grain | What it does |
| --- | --- | --- |
| `stg_uniswap_v3__swaps` | one swap | Filters Swap events, decodes addresses and signed amounts |
| `dim_pools` | one pool | Token symbols, decimals and fee rate |
| `fct_swaps` | one swap | Scales amounts by token decimals, adds price and trade side |
| `agg_daily_pool` | one pool per UTC day | Swap count, volume, estimated fees, volume weighted price |

## Design decisions

**Staging is a table, not a view.** With staging as a view, the second `fct_swaps` run asked for 3.66 TB and was rejected by my 50 GB `maximum_bytes_billed` limit. Dry runs showed that a `select` from the public logs scanned about 10 GB, while a `merge` reading the same source estimated 3.66 TB, even with a fixed date filter. With staging materialized as a table, the merge reads only that small table (about 11 MiB). I have not established why BigQuery plans the merge that way.

**Incremental merge on two columns.** One transaction can hold several swaps, so a swap is identified by `transaction_hash` and `log_index`. Each run reprocesses recent rows from the day before the newest saved swap, and the merge updates existing rows instead of duplicating them.

**Decoding.** Swap amounts are signed 256 bit integers stored as hex. The `hex_to_signed` macro reads the lowest 128 bits, which is enough for these token amounts.

## How I catch bad data

* **Tests:** not null keys, accepted values for trade side, every swap's pool exists in `dim_pools`, and a custom test that fails if any swap appears twice
* **Source freshness:** warns after 24 hours without new blocks and errors after 48. It runs separately from tests
* **Independent checks:** the decode matched a separate Python decode on 200 rows, and a sample swap's pool, log index, sender and recipient matched Etherscan
* **Cost guard:** queries over 50 GB are rejected

## Schedule

GitHub Actions runs `dbt source freshness` and `dbt build` daily at 01:00 UTC.

## Run it yourself

You need Python 3.12, a Google Cloud project with billing enabled, and a service account with BigQuery Data Editor and BigQuery Job User.

```bash
pip install "dbt-core==1.12.7" "dbt-bigquery==1.12.4"
```

Add a `uniswap_v3_dbt` profile to `~/.dbt/profiles.yml` (location `US`), then:

```bash
dbt build
```

Each run scans about 9 GB.

## Limitations

* Staging looks back 3 days, so history starts at the first run and an outage longer than that leaves a gap
* One pool only. The pool address is filtered in SQL and `dim_pools` is typed by hand. A multi pool version would derive pools from `PoolCreated` events
* Fees are estimated as the fee rate applied to USDC volume
* The daily uniqueness test on `agg_daily_pool` assumes a single pool

## How this was built

A personal project, built with AI assistance to deepen my dbt skills.
