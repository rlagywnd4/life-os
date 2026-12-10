# 웹·네이티브 DB 마이그레이션 통합

## 작업 목표

웹 Inbox·프로젝트 계획과 네이티브 달력이 같은 Supabase 데이터베이스를 사용하도록 마이그레이션을 통합한다. 앱을 직접 조작하는 확인은 이번 범위에서 제외했다.

## 구현 내용과 주요 결정

- 새 통합 브랜치에서 웹 PR #7과 네이티브 PR #5·#6의 변경을 검증했다. 기존 PR의 비교 대상과 브랜치를 유지했다.
- 운영에 적용된 `202607210001_native_calendar_mvp.sql`을 보존했다. 미적용 웹 마이그레이션 `202608030002`에서 기존 `calendar_events`에 nullable Inbox 참조와 유일 인덱스를 추가했다. 기존 분류, 장소, 시간 검증, 수정 시각 트리거와 조회·삭제 정책을 사용한다.
- 새 `convert_inbox_to_calendar_event(inbox_id, target_date)` RPC가 같은 사용자의 Inbox 행을 잠근 뒤 일정 생성과 Inbox 보관을 함께 처리한다. 이미 전환된 경우 기존 일정 ID를 돌려준다. Inbox를 삭제하면 일정에서 참조만 제거된다.
- 기존 활동의 시작 시간을 유지하면서 종일 여부를 맞췄다. 이후 클라이언트가 시작 시간만 변경하면 호환되는 종료 시간은 유지하고, 종료 시간이 새 시작 시간보다 늦지 않으면 비운다. 기존 활동의 마감일과 Today 재배치 이력을 유지한다.

## 변경 파일

- `supabase/migrations/202608030002_inbox_project_planning.sql`과 `src/types/database.ts`
- `src/features/inbox/actions.ts`와 `src/features/calendar/actions.ts`
- `tests/rls/calendar-migrations.sql`과 `tests/rls/rls-static.test.ts`
- 변경 기록, 구현 상태, 결정 기록과 이 문서

## PRD와 차이 및 남은 검증

PRD 변경은 없다. 로컬 PostgreSQL 테스트는 Supabase의 사용자 행, 요청 사용자 식별 함수와 DB 역할을 재현했다. 운영 인증, PostgREST, Vercel 배포와 물리 기기의 화면 확인은 이번 검증 범위 밖이다. 새 마이그레이션의 운영 적용은 병합 결정 후 기존 배포 흐름에서 진행한다.

## 실행 방법과 테스트 결과

- 웹에서 `pnpm exec tsc --noEmit`, `pnpm test` 27개, `pnpm build`가 통과했다.
- Xcode의 `LifeOS` scheme으로 Mac 단위 테스트 13개와 서명 없는 generic iOS 빌드가 통과했다.
- PostgreSQL 15에서 전체 마이그레이션 7개를 빈 DB에 적용했다. 별도 DB에는 네이티브 버전까지 5개를 적용하고 기존 일정·프로젝트·활동을 넣은 후 대기 중인 웹 마이그레이션 2개를 적용했다. 두 경로에서 같은 SQL 계약을 검증했고, 재실행 시 대기 마이그레이션이 없음을 확인했다.
- SQL 계약을 재실행하려면 전체 마이그레이션을 적용한 로컬 Supabase DB에서 `psql <local-db-url> -v ON_ERROR_STOP=1 -f tests/rls/calendar-migrations.sql`을 실행한다. 테스트는 변경을 롤백한다.
- 일정과 Inbox 상태가 함께 반영되는지, 재시도와 동시 요청에서 일정이 하나만 만들어지는지, 다른 사용자의 조회·삭제와 Inbox 참조가 차단되는지 검증했다. 활동 이동 후 마감일, Today 연결, 이동 이력을 확인했다.

## 다음 작업 후보

통합 PR을 검토하고 승인된 배포에서 마이그레이션 결과를 확인한다. 실제 계정에서 웹과 네이티브가 같은 일정과 Today 변경을 표시하는지 확인하는 작업은 별도로 진행할 수 있다.
