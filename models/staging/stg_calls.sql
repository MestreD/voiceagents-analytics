select 
    call_id,
	gestoria_id ,
	started_at,
	duration_seconds ,
	detected_intent,
	language,
	was_resolved,
	transferred_to_human,
	caller_hash
     from {{source('raw', 'calls')}}
