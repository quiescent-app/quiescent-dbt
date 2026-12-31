with signups as (

    select
        signup_week as week,
        count(*) as new_users
    from {{ ref('gold__dim_users') }}
    group by signup_week

),

activity as (

    select
        weeks.week,
        count(user_weeks.user_id) as active_users,
        count(user_weeks.user_id) between 1 and {{ var('min_users') - 1 }} as is_hidden,
        coalesce(sum(user_weeks.saves), 0)::bigint as saves,
        coalesce(sum(user_weeks.readings_opened), 0)::bigint as readings_opened,
        coalesce(sum(user_weeks.highlights), 0)::bigint as highlights,
        coalesce(sum(user_weeks.notes), 0)::bigint as notes,
        coalesce(sum(user_weeks.readings_finished), 0)::bigint as readings_finished
    from {{ ref('gold__dim_weeks') }} as weeks
    left join {{ ref('gold__fact_user_week') }} as user_weeks on weeks.week = user_weeks.week
    group by weeks.week

)

select
    activity.week,
    coalesce(signups.new_users, 0) as new_users,
    coalesce(sum(signups.new_users) over (order by activity.week), 0)::bigint as total_users,
    activity.active_users,
    case when not activity.is_hidden then activity.saves end as saves,
    case when not activity.is_hidden then activity.readings_opened end as readings_opened,
    case when not activity.is_hidden then activity.highlights end as highlights,
    case when not activity.is_hidden then activity.notes end as notes,
    case when not activity.is_hidden then activity.readings_finished end as readings_finished
from activity
left join signups on activity.week = signups.week
