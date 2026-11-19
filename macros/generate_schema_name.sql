{#
  Everything you build lands in ONE schema: the one in your profile.
  By default dbt would create extra schemas when a model sets a custom schema.
  We share one database with the whole class, so we switch that behaviour off.
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {{ target.schema }}
{%- endmacro %}
