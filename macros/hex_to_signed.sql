{#
  Turns a 64 character hex chunk (signed, two's complement) into a number.
  Reads the lowest 128 bits in four 32 bit pieces, which is plenty for token amounts.
#}
{% macro hex_to_signed(column, start) %}
(
  cast(cast(concat('0x', substr({{ column }}, {{ start + 32 }}, 8)) as int64) as bignumeric) * cast('79228162514264337593543950336' as bignumeric)
  + cast(cast(concat('0x', substr({{ column }}, {{ start + 40 }}, 8)) as int64) as bignumeric) * cast('18446744073709551616' as bignumeric)
  + cast(cast(concat('0x', substr({{ column }}, {{ start + 48 }}, 8)) as int64) as bignumeric) * cast('4294967296' as bignumeric)
  + cast(cast(concat('0x', substr({{ column }}, {{ start + 56 }}, 8)) as int64) as bignumeric)
  - if(substr({{ column }}, {{ start }}, 1) = 'f', cast('340282366920938463463374607431768211456' as bignumeric), 0)
)
{% endmacro %}
