# Locale Studio

Windows 시스템 로캘을 유지한 채 앱별 언어 호환성을 확인하는 독립 프로젝트입니다. 파일 변환과 자체 프로세스 로캘 진단을 지원합니다. 게임에 한국어 설정을 적용하거나 게임을 실행하지 않습니다.

## 배포 파일 확인

두 Windows 환경에서 검사한 후 별도 작업에서 배포 파일을 빌드합니다. Defender가 꺼져 있거나 서명이 오래되어 갱신에 실패하거나 검사에서 오류나 위협이 발생하면 업로드하지 않습니다. 업로드 후 ZIP을 다시 받아 SHA-256과 내부 EXE를 대조합니다. **전체 작업이 성공한 경우에만** 실행 요약의 ZIP 및 EXE 해시를 사용하세요.

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath .\LocaleStudio-x64.zip
Get-FileHash -Algorithm SHA256 -LiteralPath .\LocaleStudio.Desktop.exe
```

코드 서명이 없는 개발 빌드입니다. 해시 일치는 파일 동일성만 확인합니다. 브라우저 또는 백신에서 차단하면 실행을 중단하고 경고 세부 정보를 확인하세요.

## 시작하기

GitHub Actions의 Windows locale checks에서 성공한 실행을 열고 Artifacts의 **LocaleStudio-x64**를 받습니다. 압축을 풀고 `LocaleStudio.Desktop.exe`를 실행하세요. 소스에서 빌드할 때는 저장소 루트의 `Studio.cmd`를 더블 클릭합니다. Windows x64와 .NET Framework 4.8 환경을 권장합니다. 별도 설치와 관리자 권한이 필요하지 않습니다.

- **일반 앱** — 신뢰하는 EXE를 끌어 놓고 언어를 고른 후 실행합니다. 새 프로세스의 LANG과 LC_ALL에 ko_KR.UTF-8 같은 값을, LANGUAGE에 ko_KR:ko 같은 언어 우선순위를 지정합니다. 이미 실행 중인 인스턴스를 재사용하거나 해당 변수를 읽지 않는 앱에는 적용되지 않을 수 있습니다. Windows ANSI 코드 페이지를 바꾸지 않습니다.
- **메이플스토리** — MapleStory.exe를 선택하면 언어 선택을 잠그고 넥슨 공식 홈페이지를 엽니다(진단 버튼 클릭 시). 게임 시작은 홈페이지에서 진행합니다. 관찰 결과와 로그인 여부는 아래 기준을 따릅니다. 이 버전으로 게임에 CP949를 지정할 수 없습니다.
- **텍스트 변환** — 선택한 프로필과 UTF-8 사이에서 변환합니다. 원본과 다른 새 파일명을 선택하세요.

### 런처 및 권한 요청

같은 폴더에 MapleStory.exe가 있는 GameLauncher.exe는 메이플 런처로 인식합니다. 기본 ACP가 949가 아니면 글자가 깨질 수 있어 공식 홈페이지를 우선 제안합니다. '아니요'로 기존 런처를 직접 실행할 수도 있습니다. 선택 후 새 클라이언트를 90초간 확인합니다. 일반 실행이 Windows 오류 740으로 거절될 때만 선택한 파일의 경로를 표시하고 관리자 실행을 제안합니다. 승인하면 Windows에 해당 파일만 관리자 권한으로 실행하도록 요청합니다. 이때 언어 프로필은 전달되지 않습니다. 거절하면 재시도하지 않습니다.

권한 승인으로 ACP 936이 949로 바뀌지 않습니다. 클라이언트 접근이 제한되면 진단 결과가 미확인으로 나올 수 있습니다.

## 언어별 변환

저장소 루트에서 `Run.cmd --test`로 빌드한 다음 아래 명령을 실행합니다.

```cmd
bin\LocaleStudio.exe --profile ko-KR
bin\LocaleStudio.exe --convert utf-8 ko-KR "input.txt" "korean.txt"
bin\LocaleStudio.exe --convert ko-KR utf-8 "korean.txt" "restored.txt"
```

지원 형식은 utf-8, ko-KR(949), zh-CN(936), zh-TW(950), ja-JP(932)입니다. 입력 형식은 직접 지정합니다. UTF-8 BOM은 읽을 때 제거하며 출력은 BOM 없이 저장합니다. 파일 전체를 메모리에 읽으므로 작은 텍스트 파일에 적합합니다. 표현 불가능한 문자, 잘못된 바이트열, 기존 출력 경로는 오류로 처리합니다. 프로필은 해당 명령의 스레드에만 적용됩니다.

## Windows 호환성 검사

빌드 후 x64 Python 3.10 이상에서 `python verify.py`를 실행합니다. 앱별 매니페스트가 지원되는 환경에서는 먼저 cmd에서 `set REQUIRE_NATIVE=yes`를 지정합니다. 2025 러너에서는 각 언어의 실제 ACP를, 2022 러너에서는 기본 ACP 유지를 확인합니다. 두 환경 모두 프로필별 테스트 앱 종료 후 기본 앱의 ACP를 재검사합니다.

- findstr는 ASCII 표식으로 행을 선택한 뒤 원본 바이트가 보존되는지 확인합니다.
- x64 Windows PowerShell은 지정한 인코딩으로 두 글자를 읽어 순서를 뒤집습니다. 엔진이 결과를 UTF-8로 복원해 비교합니다.
- 외부 앱의 기본 ACP는 변경하지 않습니다. 자체 앱의 매니페스트 동작을 외부 프로그램에 일반화할 수 없습니다.

## 한국 메이플스토리 진단

1. Windows x64와 .NET Framework 4.x 환경에서 소스 ZIP을 풀고 실행 중인 메이플을 종료합니다.
2. `Run.cmd`를 실행합니다. 로컬 컴파일러가 bin 폴더에 64비트 진단 프로그램 두 개를 만듭니다.
3. 실제 `MapleStory.exe` 전체 경로를 입력합니다. 런처 경로는 사용하지 않습니다.
4. 90초 관찰 안내가 나오면 넥슨 공식 경로로 게임을 시작합니다. 화면에 나온 오류 또는 캐릭터 선택 진입 여부를 기록합니다.

| 출력 | 의미 |
|---|---|
| Default → Korean probe only → Default again | 각 진단 프로세스의 코드 페이지입니다. 게임의 코드 페이지를 읽은 값은 아닙니다. |
| 936 → 949 → 936 등 | 자체 테스트 앱에만 한국어 코드 페이지가 적용됐습니다. 이미 모두 949라면 차이를 판별할 수 없습니다. |
| Client: AMD64 | 선택한 파일의 PE 헤더가 x64입니다. |
| New client observed | 새 프로세스의 경로와 시작 시각을 확인했습니다. 로그인 성공은 별도로 확인합니다. |
| No matching new client confirmed | 시작 실패, 매우 빠른 종료, 경로 차이, 접근 제한 등을 구분할 수 없습니다. |

[Windows 앱 매니페스트 문서](https://learn.microsoft.com/windows/win32/sbscs/application-manifests#activecodepage)에 따르면 특정 로캘 지정은 Windows 11부터 지원됩니다. Windows 10에서는 비교 결과가 같을 수 있습니다. 이 설정은 다른 실행 파일에 전달되지 않습니다.

## 검증

`Run.cmd --test`는 두 프로그램을 컴파일하고 기본/한국어/기본 순으로 실행한 다음 AMD64, x86 및 잘못된 파일의 판정을 검사합니다. 게임과 계정은 사용하지 않습니다. 관찰 모드의 종료 코드는 0(관찰), 1(오류), 2(미확인)입니다.

결과 공유 시 Windows 버전, 세 ACP 값, 클라이언트 버전, 관찰 여부와 실제 화면만 남기세요. 계정과 설치 경로는 필요하지 않습니다.
