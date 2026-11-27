-- 角色判断函数；如果你库里已经有等价的 public.is_admin()，这一段可以跳过。
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role in ('owner', 'admin')
  );
$$;

grant execute on function public.is_admin() to authenticated;

-- 收件箱 / 站内通知表
-- 在 Supabase Dashboard → SQL Editor 里执行一次即可。
-- 说明：管理员发全体消息时，前端会为每个会员各写一行，保证每个人可以独立标记已读。

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  audience text not null default 'user',
  kind text not null default 'admin',
  subject text not null,
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles(id) on delete set null
);

create index if not exists messages_user_created_idx
  on public.messages (user_id, created_at desc);

alter table public.messages enable row level security;

drop policy if exists messages_select on public.messages;
create policy messages_select on public.messages
  for select using (user_id = auth.uid() or public.is_admin());

drop policy if exists messages_insert_admin on public.messages;
create policy messages_insert_admin on public.messages
  for insert with check (public.is_admin());

drop policy if exists messages_insert_self on public.messages;
create policy messages_insert_self on public.messages
  for insert with check (user_id = auth.uid() and (created_by is null or created_by = auth.uid()));

drop policy if exists messages_update_read on public.messages;
create policy messages_update_read on public.messages
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select, insert, update on public.messages to authenticated;
