with totals as (

    select coalesce(list(t order by week), []) as weekly_totals
    from {{ ref('metrics__weekly_totals') }} as t

),

targets as (

    select coalesce(list(t order by target, week), []) as weekly_targets
    from {{ ref('metrics__weekly_targets') }} as t

),

cohorts as (

    select coalesce(list(t order by signup_week, weeks_since_signup), []) as retention
    from {{ ref('metrics__retention') }} as t

),

sites as (

    select coalesce(list(t order by saves desc, domain asc), []) as domains
    from {{ ref('metrics__domains') }} as t

)

select
    '{{ run_started_at.strftime("%Y-%m-%dT%H:%M:%SZ") }}' as data_as_of,
    {{ env_var('QUIESCENT_RAW', 'data/sample') == 'data/sample' }} as is_sample,
    totals.weekly_totals,
    targets.weekly_targets,
    cohorts.retention,
    sites.domains
from totals
cross join targets
cross join cohorts
cross join sites
