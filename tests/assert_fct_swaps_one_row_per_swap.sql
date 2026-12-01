-- fails if any swap appears more than once (the unique_key has two columns)
select
  transaction_hash,
  log_index,
  count(*) as copies
from {{ ref('fct_swaps') }}
group by transaction_hash, log_index
having count(*) > 1
