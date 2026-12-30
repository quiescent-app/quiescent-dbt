select
    id as reading_id,
    user_id,
    source_type,
    source_domain as domain,
    status as shelf,
    word_count,
    created_at at time zone 'UTC' as saved_at,
    deleted_on
from {{ ref('bronze__reader_resources') }}
where
    not is_welcome_guide
    and user_id in (select users.user_id from {{ ref('silver__users') }} as users)
