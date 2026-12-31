with bounds as (

    select
        min(signup_week) as first_week,
        date_trunc(
            'week',
            timestamp '{{ var("as_of", run_started_at.strftime("%Y-%m-%d %H:%M:%S")) }}'
        ) as running_week
    from {{ ref('gold__dim_users') }}

)

select unnest(range(first_week, running_week, interval 7 days))::date as week
from bounds
