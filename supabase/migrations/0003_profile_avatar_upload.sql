-- KUNANGA: avatar upload limit aligned with the profile image validation.
-- The avatars bucket and owner-folder upload policy are created by 0001_initial_schema.sql.
update storage.buckets
set public = true,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg','image/png','image/webp']
where id = 'avatars';
