select
    domain,
    count(*) as saves,
    count(distinct user_id) as users
from {{ ref('gold__fact_save') }}
where
    domain is not null
    -- Counting a hidden week here would show its saves in the difference between two reports.
    and date_trunc('week', saved_at) in (
        select totals.week
        from {{ ref('metrics__weekly_totals') }} as totals
        where totals.saves is not null
    )
group by domain
having count(distinct user_id) >= {{ var('min_users') }}
