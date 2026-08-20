# Paper Curio 로컬 설치 복제

다른 Windows PC에 **지금 이 컴퓨터와 같은 구성**을 다시 만들기 위한 안내입니다.

구성 요약:

- Zotero 9 + [Paper Curio](https://github.com/jehyunlee/paper-curio) 플러그인
- [paper-curation](https://github.com/jehyunlee/paper-curation) (Enhanced: 리뷰·그림·컬렉션 전체 처리)
- conda 환경 `py312` (Python 3.12)
- 분석 결과(리뷰/그림/HTML)는 Google Drive `paper_curio\docs\papers`에 저장
- Zotero DB(`zotero.sqlite`)는 각 PC의 `C:\Users\<사용자>\Zotero`에 유지 (Drive에 두지 않음)

업스트림 플러그인 문서: [jehyunlee/paper-curio](https://github.com/jehyunlee/paper-curio)

---

## 이 PC(원본)에 실제로 있는 경로

| 역할 | 경로 |
|---|---|
| 이 폴더 (Drive 출력 루트) | `G:\내 드라이브\paper_curio` |
| paper-curation 코드 | `C:\Users\etuser\paper-curation` |
| 리뷰 출력 | `G:\내 드라이브\paper_curio\docs\papers` (코드 쪽 `docs\papers`가 여기로 심볼릭 링크) |
| 링크 첨부 기본 폴더 | `G:\내 드라이브\paper_curio\zotero-attachments` |
| Zotero 프로그램 | `C:\Program Files\Zotero\zotero.exe` |
| Zotero 데이터 | `C:\Users\etuser\Zotero` |
| Python | `C:\Users\etuser\miniforge3\envs\py312\python.exe` |
| 플러그인 XPI | `plugins/paper-curio.xpi` (v0.9.2) |

API 키는 git에 없습니다. 새 PC에서 사용자 환경변수 또는 `C:\Users\<사용자>\Zotero\.env`에 직접 넣습니다.

---

## 새 PC 빠른 설치

### 0. 준비

- Windows
- [Zotero 9](https://www.zotero.org/download/) 설치 후 **한 번 실행했다가 종료**
- [Miniforge](https://github.com/conda-forge/miniforge) (또는 Miniconda)
- Git
- Google Drive for Desktop → 이 저장소를 `G:\내 드라이브\paper_curio`처럼 받을 것
- Java 21 있으면 PDF 구조 추출에 유리 (없어도 PyMuPDF로 동작)

### 1. 설치 스크립트

PowerShell을 **관리자 없이** 열고, Drive의 이 폴더에서:

```powershell
cd "G:\내 드라이브\paper_curio"
powershell -ExecutionPolicy Bypass -File .\scripts\install-windows.ps1
```

Drive 경로가 다르면:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install-windows.ps1 `
  -DriveRoot "G:\내 드라이브\paper_curio"
```

스크립트가 하는 일:

1. paper-curation을 `%USERPROFILE%\paper-curation`에 클론
2. conda env `py312` 생성 + `requirements.txt` 설치
3. `docs\papers`를 이 Drive 폴더로 심볼릭 링크
4. Paper Curio XPI를 Zotero 프로필에 풀어서 설치
5. `user.js` / `config.json` 작성
6. `PAPER_CURATION_DIR`, `PAPER_CURATION_ROOT`, `ZOTERO_DIR` 사용자 환경변수 등록

심볼릭 링크가 실패하면 Windows 설정 → 개인 정보 및 보안 → 개발자 모드를 켠 뒤 다시 실행합니다.

### 2. API 키 (git에 올리지 말 것)

아래 **둘 중 하나**면 됩니다. 둘 다 쓰면 환경변수가 우선입니다.

**권장 — Windows 사용자 환경변수**

1. 시작 메뉴에서 `환경 변수 편집` 검색  
   또는 `Win + R` → `sysdm.cpl` → 고급 → 환경 변수
2. 위쪽 **사용자 변수**에 새로 만들기

| 이름 | 필수 |
|---|---|
| `ANTHROPIC_API_KEY` | 리뷰·대화용, 권장 |
| `GOOGLE_API_KEY` | 임베딩·TTS·Gemini |
| `OPENAI_API_KEY` | GPT 대화, 선택 |
| `ZOTERO_API_KEY` | 검색 논문 등록·Citedby 일괄 등록 |
| `ZOTERO_USER_ID` | 넣지 않아도 됨. API 키가 있으면 숫자 ID는 자동 조회 |

Zotero API 키 권한: **Allow library access**, **Allow write access**. 노트·그룹은 끄기.

등록 후 Zotero를 **완전히 종료했다가** 다시 실행해야 키가 보입니다.

**대안 — 로컬 `.env`**

1. `C:\Users\<사용자>\Zotero\.env`에 키 입력 (`templates/env.example` 참고)
2. 시작 메뉴가 아니라 `C:\Users\<사용자>\Zotero\start-zotero.bat`으로 Zotero 실행

### 3. Zotero에서 확인

1. Zotero 실행
2. `도구 → 플러그인` → Paper Curio 활성
3. `편집 → 설정 → Paper Curio`
   - paper-curation 루트: `C:\Users\<사용자>\paper-curation`
   - Python 경로: `...\envs\py312\python.exe`
4. 논문 PDF가 있는 컬렉션 우클릭 → **AI 대화**로 키 확인
5. 컬렉션 우클릭 → **이 컬렉션 전체 처리** (alias 예: `agents`)

결과는 `docs/papers/` (Drive)에 쌓입니다.

---

## 수동 설치 (스크립트 없이)

1. Zotero 9 설치, 한 번 실행 후 종료
2. `plugins/paper-curio.xpi` 또는 [릴리스](https://github.com/jehyunlee/paper-curio/releases/latest)의 xpi를  
   `도구 → 플러그인 → 톱니바퀴 → Install Plugin From File`
3. `git clone https://github.com/jehyunlee/paper-curation.git %USERPROFILE%\paper-curation`
4. `conda create -n py312 -c conda-forge python=3.12 pip -y`
5. `conda activate py312` 후 `pip install -r requirements.txt`
6. `mklink /D "%USERPROFILE%\paper-curation\docs\papers" "<Drive>\paper_curio\docs\papers"`
7. `templates/user.js.example`를 Zotero 프로필의 `user.js`로 복사하고 경로를 수정  
   프로필: `%APPDATA%\Zotero\Zotero\Profiles\<id>.default\`
8. `templates/config.json.example`를 `%USERPROFILE%\paper-curation\config.json`으로 복사하고 경로·이메일을 수정
9. 사용자 환경변수에 API 키 등록 후 Zotero 재시작

---

## 복사하면 안 되는 것 / 해야 하는 것

| 복사 | 이유 |
|---|---|
| 이 git 저장소 (README, scripts, templates, xpi) | 설치 재현 |
| Google Drive `docs/papers` | 이미 만든 리뷰·그림 (Drive 동기화) |
| `C:\Users\...\Zotero\zotero.sqlite`를 Drive에 두기 | **하지 말 것.** 클라우드 동기화 중 DB가 깨짐 |
| `.env`, API 키 | **git/Drive 공유 폴더에 올리지 말 것** |

논문 원본은 Zotero 동기화(zotero.org)를 켜 두면 새 PC의 Zotero가 라이브러리를 받아옵니다. 끄고 쓰면 PDF를 새 PC에 다시 넣어야 합니다.

---

## 사용

- 논문 우클릭 → `paper-curation AI 대화`
- 여러 편 선택 → Comparative Chat
- 컬렉션 우클릭 → 이 컬렉션 전체 처리 / Review HTML / Citedby

컬렉션 이름 `agents`는 원본 PC에서 쓰는 topic alias입니다. `paper-curation/config.json`의 `zotero.collections`에 맞춰 두면 됩니다.

---

## 라이선스

이 폴더의 설치 문서·스크립트는 이 저장소 기준입니다. Paper Curio / paper-curation 본문은 각각 AGPL-3.0-or-later 등 업스트림 라이선스를 따릅니다.
