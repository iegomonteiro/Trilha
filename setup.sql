-- Trilha: criação da tabela de tarefas no Supabase
-- Como usar: no painel do Supabase, abra SQL Editor > New query,
-- cole todo este arquivo e clique em Run. Pode rodar mais de uma vez.

create table if not exists public.tasks (
  id         text primary key,
  user_id    uuid not null default auth.uid()
             references auth.users (id) on delete cascade,
  title      text not null default '',
  notes      text not null default '',
  due        date,
  prio       text not null default 'media'
             check (prio in ('baixa', 'media', 'alta')),
  steps      jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists tasks_user_id_idx on public.tasks (user_id);

-- Acesso pela API: em projetos novos do Supabase, tabela nova não fica
-- acessível automaticamente. Sem este grant, o site recebe
-- "permission denied for table tasks" mesmo com as regras abaixo.
-- Só usuários logados (authenticated); visitante sem login (anon) não acessa.
grant select, insert, update, delete on table public.tasks to authenticated;

-- Segurança: cada pessoa só enxerga e altera as próprias tarefas.
alter table public.tasks enable row level security;

drop policy if exists "tasks_select_own" on public.tasks;
create policy "tasks_select_own" on public.tasks
  for select using (auth.uid() = user_id);

drop policy if exists "tasks_insert_own" on public.tasks;
create policy "tasks_insert_own" on public.tasks
  for insert with check (auth.uid() = user_id);

drop policy if exists "tasks_update_own" on public.tasks;
create policy "tasks_update_own" on public.tasks
  for update using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "tasks_delete_own" on public.tasks;
create policy "tasks_delete_own" on public.tasks
  for delete using (auth.uid() = user_id);

-- ===== Tarefas mensais =====
-- Modelo mensal: nasce sozinho todo dia 1º como tarefa normal com o
-- sufixo do mês no título (ex.: "Fechamento IPTU - janeiro").
create table if not exists public.monthly_templates (
  id           text primary key,
  user_id      uuid not null default auth.uid()
               references auth.users (id) on delete cascade,
  title        text not null default '',
  steps        jsonb not null default '[]'::jsonb,
  active       boolean not null default true,
  starts_month text not null
               check (starts_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
  resumed_month text
               check (resumed_month is null or resumed_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- Vínculo da cópia do mês na tabela de tarefas.
alter table public.tasks
  add column if not exists monthly_template_id text
    references public.monthly_templates (id) on delete set null;
alter table public.tasks
  add column if not exists monthly_month text
    check (monthly_month is null or monthly_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$');

-- Uma cópia por modelo por mês, mesmo abrindo em vários aparelhos.
create unique index if not exists tasks_monthly_unique
  on public.tasks (user_id, monthly_template_id, monthly_month)
  where monthly_template_id is not null and monthly_month is not null;

-- Registro de nascimento de cada mês. Fica mesmo se a cópia for
-- excluída, para ela não renascer no mesmo mês.
create table if not exists public.monthly_occurrences (
  template_id text not null
              references public.monthly_templates (id) on delete cascade,
  user_id     uuid not null default auth.uid()
              references auth.users (id) on delete cascade,
  month_key   text not null
              check (month_key ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
  task_id     text references public.tasks (id) on delete set null,
  created_at  timestamptz not null default now(),
  primary key (template_id, month_key)
);

create index if not exists monthly_templates_user_id_idx
  on public.monthly_templates (user_id);
create index if not exists monthly_occurrences_user_id_idx
  on public.monthly_occurrences (user_id);

grant select, insert, update, delete on table public.monthly_templates to authenticated;
grant select, insert, update, delete on table public.monthly_occurrences to authenticated;

alter table public.monthly_templates enable row level security;
alter table public.monthly_occurrences enable row level security;

drop policy if exists "monthly_templates_select_own" on public.monthly_templates;
create policy "monthly_templates_select_own" on public.monthly_templates
  for select using (auth.uid() = user_id);
drop policy if exists "monthly_templates_insert_own" on public.monthly_templates;
create policy "monthly_templates_insert_own" on public.monthly_templates
  for insert with check (auth.uid() = user_id);
drop policy if exists "monthly_templates_update_own" on public.monthly_templates;
create policy "monthly_templates_update_own" on public.monthly_templates
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "monthly_templates_delete_own" on public.monthly_templates;
create policy "monthly_templates_delete_own" on public.monthly_templates
  for delete using (auth.uid() = user_id);

drop policy if exists "monthly_occurrences_select_own" on public.monthly_occurrences;
create policy "monthly_occurrences_select_own" on public.monthly_occurrences
  for select using (auth.uid() = user_id);
drop policy if exists "monthly_occurrences_insert_own" on public.monthly_occurrences;
create policy "monthly_occurrences_insert_own" on public.monthly_occurrences
  for insert with check (auth.uid() = user_id);
drop policy if exists "monthly_occurrences_update_own" on public.monthly_occurrences;
create policy "monthly_occurrences_update_own" on public.monthly_occurrences
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "monthly_occurrences_delete_own" on public.monthly_occurrences;
create policy "monthly_occurrences_delete_own" on public.monthly_occurrences
  for delete using (auth.uid() = user_id);

-- ===== Relatório anual =====
-- Data em que a tarefa foi concluída (último passo marcado).
-- Preenchida pelo site ao concluir e limpa ao reabrir.
alter table public.tasks
  add column if not exists completed_at timestamptz;

-- Histórico antigo: recupera a data do último passo marcado.
update public.tasks t
set completed_at = to_timestamp(
  (select max((s->>'doneAt')::bigint)
     from jsonb_array_elements(t.steps) s
    where coalesce((s->>'done')::boolean, false)
      and coalesce((s->>'doneAt')::bigint, 0) > 0) / 1000.0)
where t.completed_at is null
  and jsonb_array_length(t.steps) > 0
  and not exists (
    select 1 from jsonb_array_elements(t.steps) s
     where not coalesce((s->>'done')::boolean, false))
  and exists (
    select 1 from jsonb_array_elements(t.steps) s
     where coalesce((s->>'doneAt')::bigint, 0) > 0);
