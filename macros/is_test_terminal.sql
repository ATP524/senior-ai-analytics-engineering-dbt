{% macro is_test_terminal(column_name) %}
    -- Test/diagnostic payment terminals (e.g. TEST-00, TEST-01). Real terminals are T###-##.
    COALESCE({{ column_name }} ILIKE 'TEST%', FALSE)
{% endmacro %}