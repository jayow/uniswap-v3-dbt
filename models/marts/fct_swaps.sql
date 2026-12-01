{{
  config(
    materialized='incremental',
    incremental_strategy='merge',
    unique_key=['transaction_hash', 'log_index'],
    partition_by={'field': 'block_timestamp', 'data_type': 'timestamp', 'granularity': 'day'}
  )
}}

with swaps as (

  select * from {{ ref('stg_uniswap_v3__swaps') }}

  {% if is_incremental() %}
  -- only recent rows: from one day before the newest row already saved
  where block_timestamp >= (
    select timestamp(date(max(block_timestamp)) - 1) from {{ this }}
  )
  {% endif %}

),

scaled as (

  select
    s.block_timestamp,
    s.block_number,
    s.transaction_hash,
    s.log_index,
    s.pool_address,
    s.sender,
    s.recipient,
    p.token0_symbol,
    p.token1_symbol,
    p.fee_rate,
    s.amount0_raw / cast(pow(10, p.token0_decimals) as bignumeric) as amount0,
    s.amount1_raw / cast(pow(10, p.token1_decimals) as bignumeric) as amount1
  from swaps as s
  inner join {{ ref('dim_pools') }} as p
    on s.pool_address = p.pool_address

)

select
  *,
  abs(amount0) as volume_token0,
  abs(safe_divide(amount0, amount1)) as price_token0_per_token1,
  if(amount1 < 0, 'buy', 'sell') as token1_side
from scaled
