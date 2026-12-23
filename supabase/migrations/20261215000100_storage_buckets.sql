-- Private storage buckets used by the site, as on live (15 Dec 2026).
-- Their access policies on storage.objects are in the baseline migration.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('certificates', 'certificates', false, 10485760,
   array['image/jpeg','image/png','image/webp','image/heic','application/pdf','video/mp4','video/quicktime']),
  ('proctoring', 'proctoring', false, 2097152, array['image/jpeg','image/png']),
  ('cv', 'cv', false, 10485760,
   array['application/pdf','image/jpeg','image/png','application/vnd.openxmlformats-officedocument.wordprocessingml.document','text/plain'])
on conflict (id) do nothing;
