# Implementation Status

이 문서는 현재 LifeOS 구현 상태를 기능 단위로 요약한다. 자세한 제품 기준은 로컬 전용 `docs/LIFEOS_PRD.md`, 세부 변경 내역은 [10_CHANGELOG.md](./10_CHANGELOG.md), 작업별 인수인계는 [handoffs](./handoffs/)를 참고한다.

## 작성 규칙

- 기능 구현이나 의미 있는 UX/데이터 변경 후 갱신한다.
- "완료"는 실제 실행 또는 테스트 기준으로 확인된 범위만 표시한다.
- 임시 구현, 검증 부족, 사용자 사용 후 확인할 항목을 숨기지 않는다.
- PRD와 다르거나 아직 미정인 부분은 명시한다.

## Status Legend

- `Done`: 구현 및 기본 검증 완료.
- `Partial`: 사용할 수 있으나 범위 제한 또는 보강 필요.
- `Planned`: 아직 구현 전.
- `Blocked`: 사용자 결정, 외부 설정, 계정/키 등 선행 작업 필요.

## Current Summary

| Area                                      | Status  | Notes                                                                                                                                                                                                             |
| ----------------------------------------- | ------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Product Constitution                      | Done    | PRD 원문과 Constitution v1 문서 구조가 저장소에 있음.                                                                                                                                                             |
| Auth                                      | Partial | 웹과 네이티브에 Supabase 로그인·회원가입·비밀번호 재설정 흐름이 있음. 네이티브 딥링크의 Supabase Redirect URL 등록과 실제 메일 확인이 남아 있음.                                                                  |
| Capture / Inbox | Partial | 공통 등록·관리와 프로젝트 전환을 구현했다. 웹의 미처리 목록과 Inbox → 일정 전환은 통합 브랜치에 있으며 PostgreSQL에서 원자성·재시도·접근 권한을 검증했다. |
| Projects | Partial | 공통 프로젝트·계층 활동에 웹의 5단계 계획·초안·마일스톤·기록을 통합했다. 새 프로젝트 계획 RPC와 기존 프로젝트 데이터 이관을 로컬 DB에서 확인했다. |
| Today                                     | Partial | 웹과 네이티브에서 에너지·모드·메모·휴식 이유 저장, 미완료 활동 조회, 오늘/핵심 추가, 완료 처리를 사용할 수 있음. 실제 기기 사용 검증과 오늘 선택 결과 표시 보강이 남아 있음.                                      |
| Calendar | Partial | 네이티브 월간·주간 보기와 웹의 날짜별 목록이 같은 일정 테이블을 사용한다. 기존 일정 보존과 Today 재배치를 로컬 DB에서 검증했고, 통합 마이그레이션의 운영 적용이 남았다. |
| Weekly Review                             | Partial | 네이티브에 검토할 Inbox·활성 프로젝트·최근 결과와 회고 임시 저장을 구현함. 웹의 임시 저장 버튼은 아직 DB에 연결되지 않음.                                                                                         |
| Health & Diet MVP                         | Partial | 네이티브에 전체 체크인, 프로필 설정, 체중 목표 CRUD, 최근 체중, 운동 루틴, 14일 리포트와 피드백이 있고 운영 Supabase 저장 계약을 검증함. 양 기기 UI 확인이 남아 있음.                                             |
| Native App V1 | Partial | SwiftUI·Supabase 기반 주요 흐름을 구현했다. 통합 브랜치에서 Mac 단위 테스트와 iOS 빌드를 통과했다. 2026-11-14 설치·실행 이후 기기 조작 확인은 이번 범위에서 제외했다. |
| Deployment Automation                     | Partial | GitHub 비밀값 등록, 최초 history 복구, 실제 DB migration, Vercel Production 배포, repair 없는 일반 재실행을 완료함. Vercel Production Deployment Check 등록 여부 확인 필요.                                       |
| Codex Delivery Process                    | Done    | 기능 PR은 사용자가 Preview 또는 테스트 빌드로 확인한 뒤 병합하며, 영문 Conventional Commit·한국어 PR·Squash merge·안전한 복구와 SSH·GitHub App 인증 자동화를 적용함.                                              |
| AI Memory / Life Graph                    | Planned | `life_context_*` 저장 구조 초안은 있으나, AI 관계 추천/승인 흐름은 미구현. 네이티브 생각 정리 AI는 V1 이후 기능으로 분리했다.                                                                                     |
| Finance / Travel / Content / Relationship | Planned | 문서 기준만 있음.                                                                                                                                                                                                 |

## Next Recommended Work

1. 통합 PR의 검토와 병합 결정을 진행한다. 배포 시 `main` 워크플로의 마이그레이션 미리보기와 적용 결과를 확인한다.
2. 앱 직접 조작과 실제 계정의 동기화 검증은 별도 작업으로 남겨 둔다.

## Recent Handoffs

- [2026-12-10 웹·네이티브 DB 마이그레이션 통합](./handoffs/2026-12-10-shared-calendar-migrations.md)
- [2026-08-03 Inbox Project Planning](./handoffs/2026-08-03-inbox-project-planning.md)
- [2026-07-21 Native Calendar MVP](./handoffs/2026-07-21-native-calendar-mvp.md)
- [2026-07-21 Native App Icon](./handoffs/2026-07-21-native-app-icon.md)
- [2026-07-20 Native Inbox Status and Keyboard](./handoffs/2026-07-20-native-inbox-status-keyboard.md)
- [2026-07-20 Native Web Feature Parity](./handoffs/2026-07-20-native-web-feature-parity.md)
- [2026-07-18 Native Inbox Read](./handoffs/2026-07-18-native-inbox-read.md)
- [2026-07-17 Production Deployment Smoke Test](./handoffs/2026-07-17-production-deployment-smoke-test.md)
- [2026-07-17 Supabase Migration History Repair](./handoffs/2026-07-17-supabase-migration-history-repair.md)
- [2026-07-17 Korean PR Automation](./handoffs/2026-07-17-korean-pr-automation.md)
- [2026-07-17 Git Convention](./handoffs/2026-07-17-git-convention.md)
- [2026-07-17 GitHub Authentication Automation](./handoffs/2026-07-17-github-authentication-automation.md)
- [2026-07-17 Supabase Deploy Automation](./handoffs/2026-07-17-supabase-deploy-automation.md)
- [2026-07-16 Action Hierarchy](./handoffs/2026-07-16-action-hierarchy.md)
- [2026-07-15 Click Interaction Feedback](./handoffs/2026-07-15-click-interaction-feedback.md)
- [2026-07-15 Health & Diet Current Implementation](./handoffs/2026-07-15-health-diet-current-implementation.md)
