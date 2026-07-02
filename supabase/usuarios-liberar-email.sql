-- Stark Strong — liberar e-mail preso por LOGIN ÓRFÃO (auth.users sem perfil).
-- Um órfão pode sobrar de um signUp que criou o login mas não gravou o perfil,
-- ou de remoções antigas. Ele não aparece na lista do painel (que mostra perfis),
-- então bloqueia o reuso do e-mail com "já existe" sem como limpar pela tela.
--
-- Esta RPC (SECURITY DEFINER) só apaga o login se NÃO houver perfil para ele —
-- ou seja, nunca remove um usuário gerido (esse vai pela função remover_usuario).
-- Idempotente. Rode depois de usuarios.sql.

create or replace function public.liberar_email_orfao(alvo text)
  returns boolean
  language plpgsql
  security definer
  set search_path = public
as $$
declare
  uid uuid;
begin
  if not public.tem_perm('usuarios') then
    raise exception 'Sem permissão para gerenciar usuários.';
  end if;

  select u.id into uid
  from auth.users u
  left join public.perfis p on p.id = u.id
  where lower(u.email) = lower(trim(alvo))
    and p.id is null           -- só órfãos (sem perfil)
  limit 1;

  if uid is null then
    return false;              -- nada a liberar (e-mail livre, ou pertence a um usuário gerido)
  end if;

  delete from auth.users where id = uid;
  return true;
end $$;

revoke all on function public.liberar_email_orfao(text) from public, anon;
grant execute on function public.liberar_email_orfao(text) to authenticated;
