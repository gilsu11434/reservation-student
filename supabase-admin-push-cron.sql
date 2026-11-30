-- 관리자 예약 알림 Edge Function을 1분마다 실행합니다.
-- 1) 아래 YOUR_CRON_SECRET 한 곳만 Edge Function에 등록한 실제
--    CRON_SECRET과 똑같이 교체하세요.
-- 2) Supabase SQL Editor에서 이 파일 전체를 실행하세요.
-- 실제 비밀값이 들어간 파일은 GitHub에 올리지 마세요.

create extension if not exists pg_cron with schema pg_catalog;
create extension if not exists pg_net with schema extensions;

do $setup$
declare
  v_cron_secret text := 'YOUR_CRON_SECRET';
  v_job_id bigint;
  v_command text;
  v_test_request_id bigint;
begin
  if v_cron_secret = 'YOUR_CRON_SECRET'
    or length(trim(v_cron_secret)) < 16 then
    raise exception 'YOUR_CRON_SECRET을 Edge Function에 등록한 실제 CRON_SECRET으로 교체한 뒤 다시 실행하세요.';
  end if;

  select jobid into v_job_id
  from cron.job
  where jobname = 'admin-push-every-minute';

  if v_job_id is not null then
    perform cron.unschedule(v_job_id);
  end if;

  v_command := format(
    $command$
      select net.http_post(
        url := 'https://lnbqbtoqcajqwhupkvid.supabase.co/functions/v1/admin-push',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-cron-secret', %L
        ),
        body := '{"action":"scheduled"}'::jsonb,
        timeout_milliseconds := 10000
      );
    $command$,
    v_cron_secret
  );

  perform cron.schedule(
    'admin-push-every-minute',
    '* * * * *',
    v_command
  );

  -- 저장 직후 한 번 호출해 비밀값과 Edge Function 연결도 같이 점검합니다.
  select net.http_post(
    url := 'https://lnbqbtoqcajqwhupkvid.supabase.co/functions/v1/admin-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', v_cron_secret
    ),
    body := '{"action":"scheduled"}'::jsonb,
    timeout_milliseconds := 10000
  ) into v_test_request_id;

  raise notice '자동 알림 즉시 점검 요청 번호: %', v_test_request_id;
end;
$setup$;

select jobid, jobname, schedule, active
from cron.job
where jobname = 'admin-push-every-minute';

-- 실행 직후에는 비동기 HTTP 응답 저장까지 수 초 걸릴 수 있습니다.
-- 10초 뒤 supabase-admin-push-cron-check.sql을 실행해 status_code=200인지 확인하세요.
