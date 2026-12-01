-- 창의융합프로젝트실: 일반 예약 최소 인원 2명 적용
-- 기존 예약 데이터는 그대로 유지하며, 이 파일 실행 이후 생성되는
-- 일반 시간제 예약부터 최소 2명을 요구합니다.
-- 졸업생용 연속 날짜 예약(reservation_mode = date_range)은 기존 규칙을 유지합니다.

begin;

create or replace function public.enforce_minimum_two_participants()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_reservation_mode text;
begin
  -- reservation_mode 열이 아직 없는 이전 데이터베이스에서도 실행되도록
  -- NEW 행을 jsonb로 변환해 선택적으로 읽습니다.
  v_reservation_mode := coalesce(
    to_jsonb(new)->>'reservation_mode',
    'hourly'
  );

  if v_reservation_mode <> 'date_range'
    and (new.headcount is null or new.headcount < 2) then
    raise exception '창의융합프로젝트실 일반 예약은 최소 2명 이상이어야 합니다.'
      using errcode = '23514';
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_minimum_two_participants()
from public;

drop trigger if exists reservations_enforce_minimum_two_participants
on public.reservations;

create trigger reservations_enforce_minimum_two_participants
before insert or update of headcount
on public.reservations
for each row
execute function public.enforce_minimum_two_participants();

commit;

select
  tgname as trigger_name,
  tgenabled as trigger_enabled
from pg_trigger
where tgrelid = 'public.reservations'::regclass
  and tgname = 'reservations_enforce_minimum_two_participants';
