-- table, not view: a merge reading the public logs through a view scans terabytes
{{ config(materialized='table') }}

select
  block_timestamp,
  block_number,
  transaction_hash,
  log_index,
  address as pool_address,
  concat('0x', substr(topics[safe_offset(1)], 27)) as sender,
  concat('0x', substr(topics[safe_offset(2)], 27)) as recipient,
  {{ hex_to_signed('data', 3) }} as amount0_raw,
  {{ hex_to_signed('data', 67) }} as amount1_raw,
  data as raw_data
from {{ source('ethereum', 'logs') }}
where block_timestamp >= timestamp(current_date() - 3)
  and address = '0x88e6a0c2ddd26feeb64f039a2c41296fcb3f5640'
  and topics[safe_offset(0)] = '0xc42079f94a6350d7e6235f29174924f928cc2ac818eb64fed8004e115fbcca67'