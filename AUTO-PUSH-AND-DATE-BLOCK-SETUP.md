# 자동 관리자 알림·주말/공휴일 전날 예약 차단 적용

이번 수정은 다음 두 가지를 함께 적용합니다.

- 관리자 시험 알림은 오지만 오전 9시 당일 예약 현황과 예약 시작 10분 전 알림이 오지 않는 문제 수정
- 토요일·일요일, 공휴일뿐 아니라 그 바로 전날도 예약 불가 처리

## 1. 사이트 파일 적용

수정 파일 압축을 저장소 최상위 폴더에 풀고 같은 이름의 파일을 덮어씁니다. 폴더 구조를 그대로 유지해야 합니다.

특히 다음 파일이 저장소에 있어야 합니다.

- `reservation.html`
- `scripts/reservation.js`
- `styles/style.css`
- `supabase/functions/admin-push/index.ts`
- `supabase-admin-push-cron.sql`
- `supabase-admin-push-cron-check.sql`
- `supabase-weekend-holiday-eve-block.sql`

GitHub Desktop에서 변경 파일과 새 파일이 모두 선택되었는지 확인한 뒤 `Commit to main` → `Push origin`을 진행합니다.

## 2. Edge Function 다시 배포

프로젝트 최상위 폴더에서 PowerShell을 열고 실행합니다.

```powershell
npx.cmd supabase@latest functions deploy admin-push --remote=lnbqbtoqcajqwhupkvid --no-verify-jwt --use-api
```

`Deployed Functions on project`가 표시되어야 합니다.

## 3. 주말·공휴일 전날 예약 차단 적용

Supabase `SQL Editor → New query`에서 `supabase-weekend-holiday-eve-block.sql`의 내용을 전체 실행합니다.

마지막 결과에 다음 트리거가 표시되면 정상입니다.

```text
reservations_enforce_business_day
```

이제 다음 날짜가 모두 예약 불가입니다.

- 토요일·일요일
- 대한민국 공휴일
- 금요일처럼 다음 날이 주말인 날짜
- 다음 날이 공휴일인 날짜
- 주말·공휴일에 신청할 때 연휴 직후 첫 운영일

## 4. 자동 알림 1분 작업 다시 등록

`supabase-admin-push-cron.sql` 내용을 복사해 Supabase의 새 SQL 창에 붙여 넣습니다.

중요: 로컬 파일을 수정하지 말고 **Supabase SQL Editor에 붙여 넣은 내용에서만** 아래 한 곳을 바꿉니다.

```sql
v_cron_secret text := 'YOUR_CRON_SECRET';
```

`YOUR_CRON_SECRET`만 Edge Function 비밀값으로 등록했던 실제 `CRON_SECRET`과 완전히 같은 값으로 교체한 뒤 실행합니다.

실제 비밀값을 입력한 SQL을 GitHub에 Commit하거나 Push하면 안 됩니다.

기존 `CRON_SECRET` 값을 잊었다면 새 값만 다시 만들 수 있습니다. 이 작업은 기존 아이폰·PC 알림 구독을 지우지 않습니다.

```powershell
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"
```

출력된 값을 복사해 아래 명령과 Cron SQL 양쪽에 똑같이 넣습니다.

```powershell
npx.cmd supabase@latest secrets set CRON_SECRET="새_CRON_SECRET" --remote=lnbqbtoqcajqwhupkvid
```

비밀값을 바꿨다면 2단계의 Edge Function 배포 명령도 한 번 더 실행합니다.

실행 결과는 다음과 같아야 합니다.

```text
jobname: admin-push-every-minute
schedule: * * * * *
active: true
```

## 5. 자동 알림 연결 확인

4단계 실행 후 약 10초 기다립니다. 새 SQL 창에서 `supabase-admin-push-cron-check.sql`의 내용을 전체 실행합니다.

정상 기준:

1. 첫 번째 결과: `admin-push-every-minute`, `active = true`
2. 두 번째 결과: 최근 `status = succeeded`
3. 세 번째 결과: 최근 `status_code = 200`
4. 세 번째 결과의 `content`: `"success":true`와 `"subscriptions":1` 이상

오류 판별:

- `401`, `예약 알림 작업 권한이 없습니다` → Cron SQL의 비밀값과 Edge Function의 `CRON_SECRET`이 다름
- `503`, `환경변수가 설정되지 않았습니다` → Edge Function 비밀값을 다시 등록해야 함
- `subscriptions:0` → 관리자 페이지에서 해당 아이폰 또는 PC의 알림을 다시 켜야 함
- 작업 결과가 한 줄도 없음 → `supabase-admin-push-cron.sql`을 다시 실행해야 함

## 6. 최종 확인

GitHub Pages 배포가 끝나면 예약 페이지에서 `Ctrl + Shift + R`로 새로고침합니다.

- 금요일 및 공휴일 전날이 회색으로 선택 불가인지 확인합니다.
- 관리자 페이지에서 알림 상태가 `사용 중`인지 확인합니다.
- 시험 알림은 기기 등록과 푸시 서버만 확인합니다.
- 오전 9시·예약 10분 전 자동 알림은 5단계에서 `status_code = 200`까지 확인해야 정상입니다.

오전 9시 알림은 같은 날짜에 기기별 한 번만 발송됩니다. 예약 시작 알림도 예약별·기기별 한 번만 발송됩니다.
