{% macro drop_relation_if_exists(relation_name) %}
    {% set relation = adapter.get_relation(database=target.database, schema=target.schema, identifier=relation_name) %}
    {% if relation is not none %}
        {{ log('Dropping relation: ' ~ relation_name, info=True) }}
        {{ adapter.drop_relation(relation) }}
    {% else %}
        {{ log('Relation does not exist: ' ~ relation_name, info=True) }}
    {% endif %}
{% endmacro %}
