# Decision Log

이 문서는 LifeOS 구현 중 발생한 중요한 제품/기술 결정을 기록한다. 상위 제품 기준은 로컬 전용 `docs/LIFEOS_PRD.md`이며, PRD와 충돌하거나 PRD를 바꿔야 할 가능성이 있는 내용은 여기와 handoff 문서에 먼저 기록한다.

## 작성 규칙

- 기능 구현마다 반드시 작성하지 않아도 된다.
- 데이터 모델, UX 방향, 보안, AI 메모리, MVP 범위에 영향을 주는 결정만 기록한다.
- 결정과 단순 구현 메모를 섞지 않는다.
- PRD 본문은 Codex가 임의로 수정하지 않는다.
- 결정이 임시라면 되돌릴 조건을 함께 적는다.

## Template

```text
## YYYY-MM-DD - 결정 제목

Status: Accepted | Proposed | Superseded
Scope: Product | Engineering | Data | UX | Security | AI

Context:
- 왜 결정이 필요했는가.

Decision:
- 무엇을 결정했는가.

Rationale:
- 왜 이 선택을 했는가.

Alternatives:
- 검토했지만 선택하지 않은 방법.

Impact:
- 구현, UX, 데이터, 문서에 미치는 영향.

PRD Impact:
- PRD 반영 필요 여부.
```

## 2026-12-10 - 네이티브 일정 스키마를 웹에서도 사용

상태는 Accepted, 범위는 데이터와 배포다.

- 운영에 적용한 `202607210001`을 보존한다. 아직 적용하지 않은 웹 계획 마이그레이션은 해당 테이블에 Inbox 참조만 추가하고, 기존 정책에서 같은 소유자의 Inbox 참조만 허용한다.
- 웹에서 Inbox를 일정으로 바꿀 때 기존 행을 잠근 뒤 일정 생성과 Inbox 보관을 함께 커밋한다. 소스당 일정 하나를 보장하고, 재요청에는 기존 일정 ID를 반환한다.
- 활동 시작 시간이 있으면 시간 지정 일정으로 저장한다. 네이티브 클라이언트가 시작 시간만 바꿀 때 기존 종료 시간이 새 시작 시간보다 늦으면 유지하고, 그렇지 않으면 비운다. 실행일과 마감일의 기존 역할은 유지한다.
- 빈 DB와 네이티브 스키마가 이미 있는 DB에서 같은 마이그레이션 순서를 사용한다. 실제 운영 적용은 검토 후 기존 `main` 배포 흐름에서 진행한다. PRD 변경은 없다.

## 2026-08-03 - 프로젝트 진행률은 말단 활동을 우선 계산하고 다음 행동은 명시적으로 지정한다

Status: Accepted
Scope: Product / Data / UX

Context:

- 프로젝트 단계와 부모 활동까지 단순 합산하면 하나의 실행 결과가 여러 번 진행률에 반영된다.
- 시스템이 다음 행동을 자동으로 바꾸면 사용자가 의도적으로 고른 우선순위를 덮어쓸 수 있다.

Decision:

- 완료된 프로젝트는 100%로 표시하고, 그 외에는 완료된 말단 활동 비율을 진행률로 사용한다. 실행 활동이 전혀 없을 때만 마일스톤 완료율을 사용한다.
- `projects.next_action_id`는 같은 사용자·프로젝트의 활동만 참조하도록 DB trigger로 검증한다. 값이 없을 때는 UI가 미완료 말단 활동을 추천하지만 자동 저장하지 않는다.

Rationale:

- 말단 활동은 실제 실행 단위이므로 중복 없이 진행 상태를 설명한다.
- 추천과 명시적 선택을 분리하면 사용자가 계획의 통제권을 유지한다.

Alternatives:

- 부모와 자식을 모두 합산하는 방식은 깊이가 늘수록 진행률을 왜곡하므로 제외했다.
- 다음 행동을 완료 시 자동 변경하는 방식은 사용자의 맥락·우선순위를 무시할 수 있어 제외했다.

Impact:

- 프로젝트 목록과 상세는 같은 공통 도메인 함수를 사용한다.
- 단계는 별도 테이블이 아니라 `action_items.is_stage`인 최상위 활동으로 저장한다.

PRD Impact:

- 없음. PRD의 프로젝트→다음 행동 원칙을 현재 데이터 구조에 맞게 구체화한 구현 결정이다.

## 2026-07-21 - 활동 실행일을 달력과 Today의 단일 기준으로 사용

Status: Accepted
Scope: Product / Data / UX

Context:

- 기존 `action_items.scheduled_date`와 `daily_plan_actions`가 날짜 계획을 함께 표현해 서로 다른 날짜를 가리킬 수 있었다.
- 달력 재배치는 실행 계획을 바꾸지만 마감일이나 완료 여부를 자동으로 실패 처리해서는 안 된다.

Decision:

- `action_items.scheduled_date`를 활동 실행일의 단일 기준으로 사용하고 선택적 `scheduled_time`, 독립적인 `due_date`를 추가한다.
- `daily_plan_actions`는 핵심 여부, 순서, 결과와 회고를 담당하며 활동을 옮길 때 RPC가 새 날짜의 계획으로 함께 이동한다.
- 일반 일정은 완료 가능한 프로젝트 활동과 의미가 다르므로 `calendar_events`에 분리한다.
- 재배치는 실패가 아니라 변경 이력으로 `action_schedule_changes`에 기록한다.

Rationale:

- 달력, Today, 프로젝트 상세가 같은 실행일을 사용하면 중복 상태와 날짜 불일치를 줄일 수 있다.
- 실행일과 마감일을 분리해야 현실에 맞춰 계획을 옮기면서도 외부 약속이나 최종 기한을 유지할 수 있다.

Alternatives:

- 모든 항목을 하나의 범용 달력 테이블로 만드는 방식은 활동 계층·완료·프로젝트 진행률 연결을 약화시켜 제외했다.
- 반복 규칙까지 첫 migration에 포함하는 방식은 예외 날짜와 반복 편집 정책이 아직 검증되지 않아 후속으로 미뤘다.

Impact:

- 운영 환경에 `202607210001_native_calendar_mvp.sql`을 적용해야 새 네이티브 화면을 사용할 수 있다.
- 외부 캘린더 연동과 반복 일정은 별도 데이터·UX 결정이 필요하다.

PRD Impact:

- PRD의 Today와 Plan 경험을 구체화하며 충돌은 없다. 달력에 관한 새 제품 요구는 다음 PRD 갱신 때 GPT가 반영할 후보이다.

## 2026-07-20 - 네이티브 인증 메일은 앱 전용 딥링크로 복귀

Status: Accepted
Scope: Engineering / UX / Security

Context:

- 웹에 있던 회원가입·비밀번호 재설정 기능을 iPhone과 Mac에서도 완료하려면 Supabase 인증 메일 링크가 네이티브 앱으로 돌아와야 한다.
- 기존 웹 URL로 돌아가면 비밀번호 변경은 가능하지만 네이티브 전환 이후에도 인증 완료를 위해 브라우저에 의존한다.

Decision:

- 네이티브 앱에 `lifeos` URL scheme을 등록한다.
- 가입 확인은 `lifeos://auth-callback`, 비밀번호 재설정은 `lifeos://reset-password`를 사용한다.
- 콜백 세션은 Supabase SDK가 검증하고, 재설정 콜백일 때만 새 비밀번호 입력 화면을 연다.

Rationale:

- iPhone과 Mac이 같은 콜백 계약을 공유하고 인증 흐름을 앱 안에서 마칠 수 있다.
- 인증 코드와 세션 처리를 직접 구현하지 않고 기존 Supabase PKCE 처리를 재사용한다.

Alternatives:

- 웹 URL로만 복귀하는 방식은 네이티브 사용자 흐름이 끊겨 제외했다.
- Universal Link는 별도 웹 도메인 연동과 Associated Domains 설정이 필요해 개인용 V1에는 과도하므로 제외했다.

Impact:

- Supabase Auth Redirect URL 허용 목록에 두 `lifeos://` 주소를 한 번 등록해야 한다.
- 동일 URL scheme을 사용하는 다른 앱이 설치될 가능성을 고려해, 공개 배포로 전환할 때는 Universal Link를 다시 검토한다.

PRD Impact:

- 없음. 기존 인증 기능을 네이티브에서 완결하기 위한 구현 결정이다.

## 2026-07-19 - 네이티브 Inbox 읽기는 웹과 같은 전체 상태 목록을 사용

Status: Accepted
Scope: Product / UX / Engineering

Context:

- 웹 Inbox는 미검토 여부와 관계없이 사용자의 모든 Inbox 기록을 상태와 함께 표시한다.
- 첫 네이티브 구현은 `UNREVIEWED`로 한정해, 기존 웹에서 프로젝트 전환·언젠가·폐기·보관된 항목만 있는 경우 앱이 비어 보였다.

Decision:

- 네이티브 Inbox도 상태 필터 없이 사용자의 모든 `inbox_items`를 최신순으로 읽는다.
- 각 행에 카테고리와 Inbox 상태를 함께 표시한다.

Rationale:

- 같은 계정의 웹과 네이티브에서 Inbox라는 단어가 가리키는 범위를 일치시킨다.
- 상태별 필터는 이후 검색·필터 기능과 함께 추가할 수 있다.

Alternatives:

- 미검토 항목만 보여주는 방식은 오늘의 검토 흐름에는 간결하지만, 기존 기록이 사라진 것처럼 보여 첫 사용 검증을 방해하므로 제외했다.

Impact:

- 데이터베이스와 API는 바꾸지 않는다.
- 항목 수가 많아지면 상태·카테고리 필터와 검색을 다음 범위에서 추가한다.

PRD Impact:

- 없음. 기존 웹의 Inbox 표현 범위를 네이티브에 맞춘 구현 결정이다.

## 2026-07-19 - 개인 기기 전용 원클릭 로그인은 로컬 설정에서만 허용

Status: Accepted
Scope: Engineering / UX / Security

Context:

- 네이티브 LifeOS는 한 사람이 Mac과 iPhone에서 사용하는 개인 도구이며, 매번 이메일과 비밀번호를 입력하는 것은 첫 사용 흐름을 방해한다.
- Supabase 세션은 로그인 후 유지되지만, 새 기기 또는 세션이 만료된 경우에는 다시 로그인해야 한다.

Decision:

- `Secrets.xcconfig`에 선택적으로 설정한 개인 이메일·비밀번호가 있을 때만 "내 계정으로 로그인" 버튼을 표시한다.
- 해당 파일은 Git에서 제외하며, 코드·예제·PR·로그에 실제 자격 증명을 기록하지 않는다.
- 기존의 직접 이메일·비밀번호 로그인도 유지한다.

Rationale:

- 개인 기기에서 한 번의 동작으로 기존 Supabase 계정에 로그인할 수 있다.
- 저장소에 비밀번호를 넣지 않고, 다른 환경에서는 설정을 생략해 원클릭 버튼을 표시하지 않을 수 있다.

Alternatives:

- 코드에 이메일과 비밀번호를 고정하는 방식은 공개 저장소에 자격 증명이 노출되므로 제외했다.
- Magic Link는 이메일 앱을 다시 열어야 해 현재 목표인 한 번의 동작을 만족하지 못해 제외했다.

Impact:

- 개인 설정의 비밀번호는 설치된 개인 앱 번들에 포함된다. 기기를 타인과 공유하거나 배포용 앱을 만들 때는 이 설정을 비워야 한다.
- 향후 Keychain 기반 계정 설정 화면을 만들면 앱 번들에 비밀번호를 포함하지 않는 방식으로 대체할 수 있다.

PRD Impact:

- 없음. 개인 기기의 로그인 편의 구현에 관한 결정이다.

## 2026-07-18 - 네이티브 V1은 공용 SwiftUI와 기존 Supabase를 직접 사용

Status: Accepted
Scope: Product / Engineering / Data / UX / Security

Context:

- LifeOS는 개인이 iPhone과 Mac에서 사용하는 도구이며, 두 기기 사이의 최신 데이터를 기존 Supabase로 공유해야 한다.
- 오프라인 우선, SwiftData, 유료 iCloud 동기화는 현재 V1 요구사항이 아니다.
- 첫 전환 범위는 전체 웹앱 복제가 아니라 로그인 후 기존 Inbox를 빠르게 확인하는 세로 흐름이다.

Decision:

- iOS 18과 macOS 15를 지원하는 하나의 SwiftUI 공용 앱을 만든다. Mac은 사이드바/상세 화면, iPhone은 목록 중심 탐색을 사용한다.
- 앱은 `supabase-swift`로 기존 Supabase Auth와 Data API에 직접 연결한다. Supabase는 계속 단일 원본 데이터와 기기 간 동기화 계층이다.
- 첫 구현은 이메일·비밀번호 로그인과 본인 `UNREVIEWED` Inbox 조회만 포함한다. 회원가입, 비밀번호 재설정, Inbox 변경, 검색, 실시간 갱신은 다음 범위로 남긴다.
- URL과 publishable key는 추적하지 않는 Xcode 설정 파일에서만 읽는다. service role key는 앱에 넣지 않으며, 기존 RLS를 데이터 격리 기준으로 유지한다.
- 생성된 Xcode 프로젝트와 의존성 잠금 파일을 저장소에 포함하고, XcodeGen 설정 파일을 그 원본으로 함께 관리한다.

Rationale:

- 하나의 모델과 기능 코드를 공유하면서도 각 기기의 탐색 밀도에 맞는 UI를 제공할 수 있다.
- 이미 운영 중인 Supabase 인증·RLS·데이터 구조를 재사용하면 새 동기화 계층이나 데이터 이전 없이 두 기기가 같은 내용을 볼 수 있다.
- 비밀 설정을 저장소에서 분리하면 공개 저장소와 PR 기록에 개인 연결 정보가 남지 않는다.

Alternatives:

- WKWebView로 웹앱을 감싸는 방식은 네이티브 화면 구조와 이후 기기 기능 통합의 기반이 되지 않아 선택하지 않았다.
- SwiftData와 CloudKit을 원본으로 삼는 방식은 오프라인 우선·iCloud 동기화를 지금 도입해야 하므로 제외했다.
- 서비스 역할 키를 네이티브 앱에 넣는 방식은 모든 사용자 데이터 접근 권한을 노출하므로 제외했다.

Impact:

- 기존 웹, Supabase 데이터베이스, API 계약은 변경하지 않는다.
- 네이티브 앱은 기존 `inbox_items`의 RLS 정책을 그대로 적용받는다.
- 실제 기기 실행 전에는 개인 로컬 설정에 Supabase URL과 publishable key를 넣고 iPhone 서명을 설정해야 한다.

PRD Impact:

- 없음. PRD의 방향을 바꾸지 않고 V1의 구현 경로를 구체화한 결정이다.

## 2026-07-17 - 네이티브 AI는 V1 이후 생각 정리 기능으로 분리

Status: Accepted
Scope: Product / AI / UX

Context:

- LifeOS는 iPhone과 Mac에서 사용하는 개인 도구로 전환하며, 두 기기 간 데이터 동기화는 기존 Supabase를 계속 사용하기로 했다.
- 기기 내 AI는 개인 기록을 요약·분류하는 데 유용하지만, V1의 핵심 데이터 흐름과 UI 완성보다 먼저 구현하면 범위와 검증 부담이 커진다.

Decision:

- 네이티브 AI 기능은 V1에서 구현하지 않는다.
- V1 이후 첫 AI 후보는 사용자가 선택한 메모 또는 Inbox 항목을 요약하고, 주제·미해결 질문·Inbox/프로젝트/다음 행동 후보를 제안하는 "생각 정리" 기능이다.
- AI는 선택된 최소 범위의 데이터만 참조하며, 제안을 자동 저장·실행하지 않는다.
- 지원 기기에서는 기기 내 모델을 우선 검토하되, 사용 불가 기기에서도 V1 핵심 기능은 동일하게 사용할 수 있어야 한다.

Rationale:

- 데이터 동기화와 AI 추론을 분리하면 Supabase 기반의 V1을 단순하게 완성하면서, 나중에 AI 제공자나 모델을 바꿔도 핵심 데이터 구조를 흔들지 않는다.
- 개인 기록의 민감성을 고려하면 사용자가 선택한 정보만 AI에 전달하고 최종 반영을 직접 결정하는 흐름이 적합하다.

Alternatives:

- V1에 AI 채팅과 자동 분류를 함께 넣는 방식은 UI, 프롬프트, 오류 처리, 개인정보 동의 범위를 동시에 확장하므로 제외했다.
- 모든 Supabase 기록을 자동으로 모델에 제공하는 방식은 필요한 맥락 범위와 사용자 통제가 불명확해 제외했다.

Impact:

- V1에는 AI SDK, 모델 키, AI 전용 데이터 구조를 추가하지 않는다.
- 이후 AI 기능을 시작할 때 기기 지원 조건, 출력 품질, 외부 전송 여부, 사용자 승인 UX를 별도 검증한다.

PRD Impact:

- 없음. PRD의 AI 원칙과 충돌하지 않으며, 구현 순서와 범위를 구체화한 결정이다.

## 2026-07-17 - 검증 완료 작업은 한국어 Draft PR로 자동 게시

Status: Superseded
Scope: Engineering / Process

Context:

- 로컬 작업만 남으면 다른 대화나 나중 시점에 어떤 변경이 진행됐는지 추적하기 어렵다.
- 사용자는 기능 작업 완료 후 Codex가 매번 별도 확인을 기다리지 않고 커밋과 PR 게시까지 처리하기를 원한다.

Decision:

- 범위가 명확한 LifeOS 작업은 필요한 검증 후 Codex가 관련 파일만 커밋하고 원격 브랜치에 push한다.
- 기존 PR이 있으면 갱신하고, 없으면 기본 브랜치 대상 Draft PR을 만든다.
- 커밋 메시지, PR 제목과 본문은 한국어로 작성한다.
- 사용자가 명시적으로 요청하기 전에는 PR을 merge하지 않는다.

Rationale:

- Git 커밋과 PR을 작업 단위 기록으로 사용하면 변경 이력, 검증 결과, 배포 선행 조건을 GitHub에서 확인할 수 있다.
- Draft PR은 자동 게시와 사용자 최종 검토를 함께 지원한다.
- 최상위 `AGENTS.md`에 규칙을 두면 새 Codex 대화에서도 같은 운영 방식을 적용할 수 있다.

Alternatives:

- 작업마다 커밋과 PR 여부를 다시 묻는 방식은 기록 누락과 대화 간 운영 차이를 만들 수 있어 선택하지 않았다.
- 자동 merge는 프로덕션 배포와 DB 변경을 촉발할 수 있어 제외했다.

Impact:

- 향후 범위가 명확한 구현 작업은 검증 이후 기본적으로 GitHub Draft PR까지 게시된다.
- 관련 없는 변경이 섞였거나 인증·검증 문제가 있으면 자동 게시 대신 사용자 확인이 필요하다.

PRD Impact:

- 없음. Codex 작업 전달과 변경 추적 방식에 관한 운영 결정이다.

## 2026-07-17 - 기능 인수 확인 중심의 Git 컨벤션

Status: Accepted
Scope: Engineering / Process

Context:

- LifeOS는 현재 한 명이 사용하는 개인 서비스이며, 사용자는 코드 리뷰보다 구현된 기능을 직접 확인하고 병합 여부를 결정하기를 원한다.
- 모든 변경에 PR을 강제하면 단순 유지보수에도 불필요한 절차가 생기지만, 사용자 기능을 확인하기 전에 `main`에 반영하면 배포 기준이 흐려진다.
- 현재 웹앱은 Vercel Preview를 제공하고, 이후 Swift 앱에서도 테스트 빌드로 같은 인수 확인 흐름을 유지할 수 있어야 한다.

Decision:

- 사용자 기능과 위험도가 높은 변경은 기능 단위 PR로 만들고, 사용자가 Preview 또는 테스트 빌드에서 직접 확인한 뒤 요청하면 Squash merge한다.
- 단순 문서·포맷·내부 기록처럼 사용자 확인이 불필요한 작은 유지보수는 `main`에 직접 커밋할 수 있다.
- 브랜치와 커밋은 영문 Conventional Commit 형식을 사용하고, PR 제목과 본문은 한국어로 작성한다.
- `main`의 최종 Squash 커밋에는 PR 번호를 남기고, 병합한 작업 브랜치는 삭제한다.
- `main`에는 force push하지 않으며, 장애는 revert 또는 긴급 수정으로 복구한다.

Rationale:

- PR을 코드 검토 절차가 아니라 기능 인수 확인과 변경 기록으로 사용하면 한 명의 사용자도 배포 전 결과를 직접 판단할 수 있다.
- Preview와 테스트 빌드라는 결과물 중심 기준은 웹앱에서 Swift 앱으로 전환해도 유지된다.
- 직접 커밋 예외를 작은 유지보수로 제한하면 필요한 통제와 작업 속도를 함께 유지할 수 있다.

Alternatives:

- 모든 변경에 PR을 강제하는 방식은 기록은 촘촘하지만 개인 프로젝트의 작은 유지보수에는 과도하다.
- 모든 변경을 `main`에 직접 반영하는 방식은 기능 확인과 배포 이력이 섞여 되돌리기와 추적이 어려워 제외했다.
- 모든 PR을 Draft로 게시하는 기존 방식은 완료된 기능에 사용자가 추가 상태 변경을 해야 하므로 대체했다.

Impact:

- 기능 PR은 Ready for review 상태로 사용자 확인용 결과물과 테스트 정보를 제공한다.
- 병합 전에는 최신 `main` 기준 검증을 다시 수행하고, 병합 뒤에는 배포 상태와 핵심 흐름을 확인한다.
- GitHub PR 템플릿을 사용해 사용자 확인 항목을 일관되게 기록한다.

PRD Impact:

- 없음. 제품 요구사항이 아닌 저장소 작업·배포 운영 방식이다.

## 2026-07-17 - 저장소 전용 GitHub App 인증 자동화

Status: Accepted
Scope: Engineering / Security / Process

Context:

- GitHub CLI의 사용자 토큰이 무효화되면 Codex가 push 이후 PR을 자동 게시할 수 없고, 사용자가 매번 재인증해야 한다.
- 개인 토큰을 저장소나 환경 파일에 장기 보관하는 방식은 유출 범위가 넓고 자동 갱신할 수 없다.

Decision:

- Git push는 계정에 등록한 Mac SSH 키를 사용한다.
- PR 생성·조회·병합은 `life-os` 저장소에만 설치한 `LifeOS Codex Automation` GitHub App의 설치 토큰을 사용한다.
- App 비공개 키는 Mac 키체인에만 보관하고, 저장소의 `scripts/gh-lifeos`는 필요할 때마다 짧은 수명의 토큰을 발급해 `gh`에 전달한다.
- App 권한은 코드와 Pull Request 읽기·쓰기로 제한하고, webhook과 전체 저장소 접근은 사용하지 않는다.

Rationale:

- SSH는 사용자 토큰 만료와 무관하게 Git 전송을 수행한다.
- App 설치 토큰은 짧게 유지되지만 비공개 키로 자동 발급되므로 사용자 재로그인 없이 GitHub API 작업을 수행할 수 있다.
- 키체인·저장소 제한·최소 권한 조합은 자동화와 키 유출 방지 사이의 균형을 맞춘다.

Alternatives:

- GitHub CLI OAuth 토큰을 다시 로그인해 사용하는 방식은 간단하지만 무효화 시 동일한 중단이 반복된다.
- 장기 개인 액세스 토큰을 환경 변수나 파일에 저장하는 방식은 갱신 부담과 노출 범위가 커 제외했다.

Impact:

- 이후 Codex는 `scripts/gh-lifeos`로 PR 자동화 작업을 수행한다.
- 새 Mac 또는 새 클론에는 GitHub App 키를 다시 키체인에 저장하고 로컬 App ID 설정을 해야 한다.

PRD Impact:

- 없음. 저장소 운영 인증 방식 변경이다.

## 2026-07-17 - 검증된 기존 스키마만 최초 migration history로 복구

Status: Accepted
Scope: Engineering / Data

Context:

- 최초 Supabase 자동 배포가 이미 존재하는 `inbox_category` 타입을 다시 만들려다 실패했다.
- 프로덕션 스키마 일부는 SQL Editor로 적용됐지만 `supabase_migrations.schema_migrations`에는 적용 이력이 없었다.
- 존재 여부가 확인되지 않은 migration까지 적용 완료로 기록하면 실제 스키마가 누락될 수 있다.

Decision:

- 프로덕션 API 스키마에서 테이블과 RPC 존재가 확인된 `202607150001`, `202607150002`만 기존 적용분으로 인정한다.
- 명시적인 수동 실행과 `repair_legacy_history` 입력이 있을 때만 두 버전의 migration history를 복구한다.
- 존재하지 않은 `202607150003`과 `202607160001`은 repair 대상에서 제외하고 일반 `db push`로 적용한다.

Rationale:

- 실제 스키마와 migration history를 분리해 확인하면 중복 DDL 실행과 미적용 스키마 은폐를 함께 막을 수 있다.
- 수동 boolean 입력은 특수한 최초 복구가 일반 `main` 배포마다 반복되는 것을 막는다.

Alternatives:

- 네 migration을 모두 적용 완료로 기록하는 방식은 아직 존재하지 않는 테이블과 컬럼을 누락시키므로 제외했다.
- 초기 migration을 모두 idempotent SQL로 다시 작성하는 방식은 이미 운영 중인 스키마 정의를 광범위하게 바꿔야 해 제외했다.

Impact:

- 최초 1회는 수동 workflow dispatch로 이력을 복구하고, 이후에는 기존 자동 배포 흐름을 그대로 사용한다.
- 다른 프로젝트에서는 스키마 확인 없이 이 옵션을 사용하면 안 된다.

PRD Impact:

- 없음. 기존 프로덕션 DB의 배포 이력을 안전하게 정합화하는 운영 결정이다.

## 2026-07-17 - DB 마이그레이션을 Vercel 프로덕션 승격 조건으로 사용

Status: Accepted
Scope: Engineering / Data / Security

Context:

- 계층형 활동 코드가 배포되기 전에 `parent_action_id` 데이터베이스 마이그레이션이 적용되어야 한다.
- 기존 Vercel Git 자동 배포는 유지하면서 Supabase 자동화와 앱 공개 순서를 보장해야 한다.
- 기존 GitHub Actions의 Vercel CLI 배포는 필요한 Vercel secrets가 등록되지 않아 첫 실행부터 실패했다.

Decision:

- 기존 `main` GitHub Actions 워크플로가 검사와 애플리케이션 빌드 후 Supabase migration dry-run과 적용을 수행한다.
- Vercel Git Integration은 빌드를 담당하고, GitHub Actions의 `Test and migrate production database` 체크를 Production Deployment Check로 등록해 migration 성공 전 프로덕션 승격을 막는다.
- Supabase account token과 DB 비밀번호는 GitHub Actions secrets, project ref는 variable로 관리한다.
- Supabase CLI 버전은 워크플로에 고정한다.

Rationale:

- 코드가 빌드되지 않으면 DB를 변경하지 않고, DB 변경이 실패하면 Vercel이 새 앱을 프로덕션 도메인에 노출하지 않는다.
- 하나의 concurrency group과 직렬 단계가 동시에 여러 프로덕션 마이그레이션을 실행하는 위험을 줄인다.
- 비밀값을 저장소 및 브라우저 환경에서 분리한다.
- Vercel CLI 인증값과 중복 프로덕션 배포를 제거하면서 기존 Preview 배포 흐름을 유지한다.

Alternatives:

- Vercel CLI로 다시 빌드·배포하는 방식은 Vercel secrets와 중복 빌드가 필요해 제외했다.
- Deployment Check 없이 Vercel과 Supabase를 독립 실행하는 방식은 실행 순서 경쟁 때문에 선택하지 않았다.

Impact:

- GitHub에 `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `SUPABASE_PROJECT_ID`를 등록하고 Vercel에서 GitHub Actions Deployment Check를 선택해야 안전한 프로덕션 승격이 동작한다.
- 기존 원격 DB를 수동 SQL로 구성했다면 최초 실행 전에 migration history 정합성을 확인해야 한다.
- DB 적용 후 Vercel 빌드 실패는 완전히 원자적으로 되돌릴 수 없으므로 프로덕션 migration은 이전 앱과 호환되게 작성한다.

PRD Impact:

- 없음. 배포 안정성과 비밀값 운영 방식에 관한 구현 결정이다.

## 2026-07-16 - 활동 계층을 자기 참조 구조로 관리

Status: Accepted
Scope: Product / Data / UX

Context:

- 활동을 필요한 만큼 더 작은 활동으로 나누고, 생성 후에도 다른 부모 아래로 옮길 수 있어야 한다.
- 계층형 데이터의 진행률과 부모 완료 상태를 어떤 기준으로 계산할지 정해야 한다.

Decision:

- 기존 `action_items`에 nullable 자기 참조 키 `parent_action_id`를 추가한다.
- 부모는 같은 사용자와 같은 프로젝트에 속한 활동만 허용하며 자기 자신 또는 자신의 후손 아래로 이동하는 순환 관계는 데이터베이스 트리거로 거부한다.
- 부모 활동의 완료 개수와 진행률은 직계 자식만이 아니라 전체 후손 활동을 기준으로 계산하고 `DONE` 상태만 완료로 센다.
- 전체 후손이 완료되어도 부모 상태는 변경하지 않고 사용자에게 별도 완료 액션을 제안한다.

Rationale:

- 자기 참조 모델은 별도 관계 테이블 없이 한 활동당 하나의 부모라는 요구를 직접 표현하고 깊이를 고정하지 않는다.
- 전체 후손 기준 진행률은 여러 단계로 세분화된 활동에서도 실제 남은 작업을 일관되게 보여준다.
- 명시적인 완료 액션은 하위 활동의 완료와 상위 목표의 달성을 같은 의미로 단정하지 않는다.

Alternatives:

- 고정된 2~3단계 컬럼 구조는 깊이 제한 요구와 맞지 않아 제외했다.
- 모든 하위 활동 완료 시 부모를 자동 완료하는 방식은 사용자의 최종 판단을 건너뛰므로 제외했다.
- 직계 자식만 진행률에 포함하는 방식은 더 깊은 활동의 상태를 숨길 수 있어 제외했다.

Impact:

- 모든 환경에 `202607160001_action_hierarchy.sql` 마이그레이션을 적용해야 한다.
- 프로젝트 상세 화면이 평면 미완료/완료 목록에서 하나의 계층 트리로 바뀐다.
- 트리 전체를 조회해 클라이언트에서 진행률을 계산하므로 활동 수가 크게 늘면 집계 쿼리 또는 서버 계산을 검토한다.

PRD Impact:

- 기존 PRD의 Project/Task 및 작은 행동 개념을 구체화하며 충돌은 없다. PRD 원문은 수정하지 않았다.

## 2026-07-15 - Constitution v1 문서 구조 채택

Status: Accepted
Scope: Product / Engineering

Context:

- `LifeOS_PRD_v0.1.md`를 구현의 상위 기준으로 사용하면서, 실제 구현 기록과 제품 개념 문서를 분리할 필요가 생겼다.

Decision:

- PRD 원문은 `docs/LIFEOS_PRD.md`에 보관한다.
- 구현 변경 기록은 `docs/10_CHANGELOG.md`, 현재 상태는 `docs/11_IMPLEMENTATION_STATUS.md`, 작업별 인수인계는 `docs/handoffs/`에 기록한다.
- 제품/기술 결정은 이 문서에 기록한다.

Rationale:

- 기능 구현 중 PRD를 직접 수정하면 개념 변경과 코드 변경의 경계가 흐려진다.
- 작은 기능 단위로 구현하고 실제 사용 피드백을 별도 반영하는 운영 방식에 맞춘다.

Impact:

- 앞으로 기능 구현 작업은 changelog, implementation status, handoff 갱신을 완료 조건에 포함한다.

PRD Impact:

- 없음. PRD 원문은 그대로 기준 문서로 둔다.
