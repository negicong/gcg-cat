-- 港城莞小流浪：Supabase Storage 图片桶与 RLS
-- 在 Supabase Dashboard -> SQL Editor 执行一次即可，可重复执行。
-- 前端上传路径：<auth.uid()>/<kind>/<file>.jpg，图片通过 public URL + CDN 访问。

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'cat-photos',
  'cat-photos',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- 公开读：档案、留言、页面图都用 public URL，任何访客可读。
drop policy if exists "cat_photos_public_read" on storage.objects;
create policy "cat_photos_public_read"
on storage.objects for select
to anon, authenticated
using (bucket_id = 'cat-photos');

-- 登录用户只能往自己的 uid 目录上传；管理员和会员都走这一条。
drop policy if exists "cat_photos_user_insert" on storage.objects;
create policy "cat_photos_user_insert"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'cat-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- 备用：主管理员可删自己桶里的历史图（当前页面没有自动调用，留作后台维护）。
drop policy if exists "cat_photos_admin_delete" on storage.objects;
create policy "cat_photos_admin_delete"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'cat-photos'
  and public.is_admin()
);
