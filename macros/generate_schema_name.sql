{# Use a layer's name as its schema. dbt's default would call it main_silver. #}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {{ custom_schema_name or target.schema }}
{%- endmacro %}
