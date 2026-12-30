select * from {{ source('raw', 'reader_sessions') }}
