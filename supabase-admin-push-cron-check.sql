-- 관리자 자동 알림 상태 점검 전용 SQL
-- CRON_SECRET을 입력할 필요 없이 Supabase SQL Editor에서 전체 실행하세요.

select
  jobid,
  jobname,
  schedule,
  active
from cron.job
where jobname = 'admin-push-every-minute';

select
  status,
  return_message,
  start_time,
  end_time
from cron.job_run_details
where jobid in (
  select jobid
  from cron.job
  where jobname = 'admin-push-every-minute'
)
order by start_time desc
limit 10;

select
  id,
  status_code,
  timed_out,
  content,
  created
from net._http_response
where content like '%subscriptions%'
   or content like '%예약 알림 작업 권한%'
   or content like '%환경변수%'
order by created desc
limit 10;
