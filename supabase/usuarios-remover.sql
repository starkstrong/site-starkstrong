-- Stark Strong — remover usuário de vez pelo /admin (login + perfil).
-- RPC SECURITY DEFINER: roda como dono (postgres) e apaga de auth.users;
-- o perfil cai junto por causa do "on delete cascade" em perfis.id.
-- Só quem tem a permissão 'usuarios' chama; regras iguais às da guarda de perfis.
-- Idempotente. Rode depois de usuarios.sql.

create or replace function public.remover_usuario(uid uuid)
  returns void
  language plpgsql
  security definer
  set search_path = public
as $$
declare
  alvo_papel text;
begin
  if not public.tem_perm('usuarios') then
    raise exception 'Sem permissão para remover usuários.';
  end if;
  if uid = auth.uid() then
    raise exception 'Você não pode remover a si mesmo.';
  end if;

  select papel into alvo_papel from public.perfis where id = uid;
  if alvo_papel is null then
    raise exception 'Usuário não encontrado.';
  end if;
  if alvo_papel = 'admin' and not public.eh_admin() then
    raise exception 'Apenas um admin pode remover um administrador.';
  end if;

  delete from auth.users where id = uid;  -- cascade remove o perfil
end $$;

revoke all on function public.remover_usuario(uuid) from public, anon;
grant execute on function public.remover_usuario(uuid) to authenticated;
