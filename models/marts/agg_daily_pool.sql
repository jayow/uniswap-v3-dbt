{{ config(materialized='table') }}

-- grain: one row per pool per day (UTC)
select
  date(block_timestamp) as swap_date,
  pool_address,
  token0_symbol,
  token1_symbol,
  count(*) as swap_count,
  count(distinct transaction_hash) as transaction_count,
  countif(token1_side = 'buy') as token1_buy_count,
  countif(token1_side = 'sell') as token1_sell_count,
  sum(volume_token0) as volume_token0,
  -- estimate: pool fee rate applied to token0 volume
  sum(volume_token0 * cast(fee_rate as bignumeric)) as estimated_fees_token0,
  -- volume weighted average price
  safe_divide(sum(volume_token0), sum(abs(amount1))) as vwap_token0_per_token1
from {{ ref('fct_swaps') }}
group by
  date(block_timestamp),
  pool_address,
  token0_symbol,
  token1_symbol
