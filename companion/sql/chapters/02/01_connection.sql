SELECT current_database() AS database_name,
       current_user AS role_name,
       current_setting('server_version_num') AS server_version_num,
       current_setting('TimeZone') AS session_zone,
       current_schema() AS active_schema;
