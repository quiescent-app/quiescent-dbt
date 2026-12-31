with saves as (

    select * from {{ ref('gold__fact_save') }}

),

chances as (

    select
        'activated' as target,
        0.6 as goal,
        signup_week as week,
        user_id,
        is_activated as is_met
    from {{ ref('gold__dim_users') }}

    union all

    select
        'opened' as target,
        null as goal,
        date_trunc('week', saved_at)::date as week,
        user_id,
        is_opened_in_7_days as is_met
    from saves

    union all

    select
        'annotated' as target,
        0.5 as goal,
        date_trunc('week', first_opened_at)::date as week,
        user_id,
        is_annotated_in_7_days as is_met
    from saves
    where first_opened_at is not null

    union all

    -- One chance per reader: coming back to any of the week's articles is enough.
    select
        'reopened' as target,
        0.4 as goal,
        date_trunc('week', first_opened_at)::date as week,
        user_id,
        bool_or(is_reopened_in_7_days) as is_met
    from saves
    where first_opened_at is not null
    group by all

)

select
    target,
    goal,
    week,
    count(*) as counted,
    count(*) filter (where is_met) as met
from chances
-- People of the last finished week have not all had their 7 days yet.
where week < (select max(weeks.week) from {{ ref('gold__dim_weeks') }} as weeks)
group by all
having count(distinct user_id) >= {{ var('min_users') }}
