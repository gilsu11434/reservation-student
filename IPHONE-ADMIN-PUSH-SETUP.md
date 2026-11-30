# 관리자 아이폰·PC 예약 알림 설정

이 기능은 승인된 관리자에게만 아이폰 또는 PC 알림을 전송합니다.

- 매일 오전 9시: 오늘의 전체 예약 시간과 승인 상태
- 예약 시작 약 10분 전: 해당 예약 시간과 승인 상태
- 잠금화면 알림에는 예약자 이름·이메일·전화번호를 표시하지 않습니다.

## 1. 데이터베이스 설정

Supabase `SQL Editor → New query`에서 `supabase-admin-push-notifications.sql`을 전체 실행합니다.

## 2. 푸시 키 생성

프로젝트 최상위 폴더에서 PowerShell을 열고 다음 명령을 실행합니다.

```powershell
node .\scripts\generate-vapid-keys.mjs
```

출력되는 `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `CRON_SECRET`을 안전한 곳에 복사합니다. `VAPID_PRIVATE_KEY`와 `CRON_SECRET`은 GitHub에 올리면 안 됩니다.

## 3. Supabase CLI 연결

```powershell
npx.cmd supabase@latest login
```

`npx.cmd` 방식의 Supabase CLI는 Node.js 20 이상이 필요합니다. PowerShell에서 `npx.ps1` 실행 정책 오류가 발생하지 않도록 이 문서에서는 `npx.cmd`를 사용합니다.

## 4. 비밀값 등록과 Edge Function 배포

아래 따옴표 안에 2단계에서 생성된 실제 값을 넣습니다.

```powershell
npx.cmd supabase@latest secrets set VAPID_PUBLIC_KEY="실제_PUBLIC_KEY" VAPID_PRIVATE_KEY="실제_PRIVATE_KEY" CRON_SECRET="실제_CRON_SECRET" VAPID_SUBJECT="mailto:gilsu8213@cau.ac.kr" --remote=lnbqbtoqcajqwhupkvid
npx.cmd supabase@latest functions deploy admin-push --remote=lnbqbtoqcajqwhupkvid --no-verify-jwt --use-api
```

`--no-verify-jwt`를 사용하더라도 함수 내부에서 관리자 로그인과 Cron 비밀값을 다시 검사합니다.

사이트에 `Failed to send a request to the Edge Function`이 표시되면 위의 배포 명령을 다시 실행해야 합니다. 최신 함수는 Supabase 클라이언트의 CORS 헤더 목록을 자동으로 사용하므로, 파일을 교체한 뒤 반드시 재배포합니다.

## 5. 자동 알림 작업 등록

`supabase-admin-push-cron.sql`을 열어 `YOUR_CRON_SECRET` 한 곳을 2단계에서 생성하고 Edge Function 비밀값으로 등록한 실제 `CRON_SECRET`과 **완전히 같은 값**으로 교체합니다.

교체한 SQL은 Supabase SQL Editor에서만 실행하고, 실제 비밀값이 들어간 파일은 GitHub에 올리지 않습니다.

이 파일은 기존 `admin-push-every-minute` 작업을 지운 뒤 1분 주기로 다시 만들고, 즉시 한 번 시험 호출합니다. 실행 결과에 아래 값이 표시되어야 합니다.

- `jobname`: `admin-push-every-minute`
- `schedule`: `* * * * *`
- `active`: `true`

SQL 실행 약 10초 뒤 새 SQL 창에서 `supabase-admin-push-cron-check.sql`을 전체 실행합니다.

- 첫 번째 결과에 위 작업이 한 줄 표시되어야 합니다.
- 두 번째 결과의 최근 `status`가 `succeeded`여야 합니다.
- 세 번째 결과의 최근 `status_code`가 `200`이고 `content`에 `"success":true`가 있어야 합니다.
- `401` 또는 `예약 알림 작업 권한이 없습니다`가 나오면 Edge Function의 `CRON_SECRET`과 Cron SQL에 입력한 값이 서로 다른 것입니다.

시험 알림은 브라우저에서 직접 Edge Function을 호출하므로, 시험 알림이 오더라도 이 Cron 작업이 없거나 비밀값이 다르면 오전 9시·예약 10분 전 자동 알림은 오지 않습니다.

기존 `CRON_SECRET` 원문을 잊었다면 다음 명령으로 새 값만 생성합니다. VAPID 키는 바꾸지 않으므로 기존 기기 구독이 유지됩니다.

```powershell
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"
npx.cmd supabase@latest secrets set CRON_SECRET="방금_생성한_값" --remote=lnbqbtoqcajqwhupkvid
npx.cmd supabase@latest functions deploy admin-push --remote=lnbqbtoqcajqwhupkvid --no-verify-jwt --use-api
```

방금 생성한 같은 값을 Cron SQL의 `YOUR_CRON_SECRET`에도 입력해야 합니다.

## 6. 사이트 배포

프로젝트 파일을 GitHub에 Commit하고 Push합니다. GitHub Pages 배포가 끝나면 아이폰의 기존 홈 화면 아이콘을 삭제하고 다음 순서로 다시 등록하는 것이 안전합니다.

1. Safari에서 배포된 `admin.html`을 엽니다.
2. 공유 버튼 → `홈 화면에 추가`를 누릅니다.
3. 홈 화면의 `창의융합실 관리` 아이콘으로 실행합니다.
4. 관리자 계정으로 로그인합니다.
5. 관리자 페이지의 `아이폰 알림 켜기`를 누릅니다.
6. iOS 알림 요청에서 `허용`을 누릅니다.
7. `시험 알림 보내기`로 정상 수신을 확인합니다.

## 7. 동작 확인

- 관리자 페이지에서 알림을 끄면 해당 아이폰 구독만 삭제됩니다.
- 다른 관리자 아이폰도 각 기기에서 한 번씩 알림을 켜야 합니다.
- 관리자 권한이 취소된 계정에는 더 이상 알림을 보내지 않습니다.
- iOS 푸시는 네트워크와 절전 상태에 따라 수 초 정도 늦을 수 있습니다.
- 오전 9시 알림은 중복 방지 기록을 사용하므로 같은 날짜에는 기기별로 한 번만 전송됩니다.
- Cron이 09:00에 잠시 지연되더라도 9시 안에 복구되면 당일 예약 현황을 한 번 전송합니다.

## 8. PC 알림 등록

1. 알림을 받을 PC의 Chrome 또는 Edge에서 관리자 페이지를 엽니다.
2. 관리자 계정으로 로그인합니다.
3. `PC 알림 켜기`를 누릅니다.
4. 브라우저의 알림 권한 요청에서 `허용`을 선택합니다.
5. `시험 알림 보내기`로 수신을 확인합니다.

아이폰과 PC는 각각 별도의 기기 구독이므로 두 기기에서 한 번씩 등록해야 합니다. 아이폰에서 PC 알림을 대신 켜거나 PC에서 아이폰 알림을 대신 켤 수는 없습니다.
