select
    id as user_id,
    created_at at time zone 'UTC' as signed_up_at
from {{ ref('bronze__users') }}
where not is_internal
