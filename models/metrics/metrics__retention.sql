select
    users.signup_week,
    date_diff('week', users.signup_week, weeks.week) as weeks_since_signup,
    count(*) as users,
    count(activity.user_id) as active_users
from {{ ref('gold__dim_users') }} as users
inner join {{ ref('gold__dim_weeks') }} as weeks
    on users.signup_week <= weeks.week
left join {{ ref('gold__fact_user_week') }} as activity
    on
        users.user_id = activity.user_id
        and weeks.week = activity.week
group by all
having count(*) >= {{ var('min_users') }}
