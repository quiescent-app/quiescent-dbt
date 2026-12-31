select
    id as visit_id,
    user_id,
    resource_id as reading_id,
    created_at at time zone 'UTC' as opened_at,
    active_days,
    initial_progress as progress_before,
    progress as progress_after
from {{ ref('bronze__reader_sessions') }}
where resource_id in (select readings.reading_id from {{ ref('silver__readings') }} as readings)
