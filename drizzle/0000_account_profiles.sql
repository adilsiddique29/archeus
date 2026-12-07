CREATE TABLE account_profiles (
  user_id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL CHECK (length(name) <= 60),
  apps_json TEXT NOT NULL CHECK (
    json_valid(apps_json)
    AND json_type(apps_json) = 'array'
    AND json_array_length(apps_json) <= 6
  ),
  revision INTEGER NOT NULL CHECK (revision BETWEEN 1 AND 9007199254740991)
);
