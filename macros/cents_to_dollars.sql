{#
  Raw money columns are stored in integer cents. Every staging model needs the same conversion,
  so it is written once, here.

  Use it like this:   {{ cents_to_dollars('amount_cents') }} as amount
  It compiles to:     round(amount_cents / 100.0, 2) as amount
#}
{% macro cents_to_dollars(column_name) %}
    round({{ column_name }} / 100.0, 2)
{%- endmacro %}
