{{ config(
    materialized='external',
    format='json',
    location=env_var('QUIESCENT_METRICS', 'data/metrics.json')
) }}

select * from {{ ref('metrics__report') }}
