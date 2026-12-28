# PortableProfile

GUI와 별개로 동작하는 Windows용 콘솔 도구입니다. 독립 실행형 x86 또는 AMD64 프로그램에 Windows의 외부 매니페스트를 적용할 수 있는지 확인합니다. 원본, 레지스트리, 호스트 시스템 로캘을 수정하지 않습니다.

## 사용 범위

- 단일 EXE만으로 동작하고 매니페스트를 내장하지 않은 신뢰할 수 있는 앱에 사용합니다. 설치형 앱의 DLL과 데이터는 복사하지 않습니다.
- 내장 실행 매니페스트가 있거나 리소스를 읽을 수 없거나 같은 이름의 외부 매니페스트가 있으면 중단합니다. 게임 런처와 메이플 클라이언트의 내장 설정을 대체하지 않습니다.
- 출력 폴더는 새 경로여야 합니다. 성공하면 원본과 SHA-256이 같은 EXE와 해당 EXE 전용 설정 파일을 저장합니다. 프로그램을 자동 실행하지 않습니다.
- 사용 가능한 태그는 ko-KR, zh-CN, zh-TW, ja-JP입니다. Windows 11 이상에서 특정 언어별 코드 페이지 선택이 지원됩니다. 파일 생성만으로 해당 앱의 실행 중 ACP까지 보증할 수 없습니다.

## 빌드와 사용

저장소 루트의 Windows PowerShell에서 실행하세요.

```powershell
& "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /platform:x64 /main:PortableProfile /out:PortableProfile.exe .\engine\PortableProfile.cs LocaleStudio.cs LocaleEngine.cs LocaleManifest.cs
.\PortableProfile.exe C:\Tools\Example.exe .\Example-Korean ko-KR
```

프로필을 삭제하려면 만든 출력 폴더만 제거하면 됩니다. 기존 EXE 옆에 설정 파일을 설치하지 않습니다.

## 검증 범위

GitHub Windows Server 2025에서 LuaJIT 원본 소스를 커밋 `b82d612fe6d4d9901e63cb9fb9d7ddd201b03180`으로 고정하고 공식 빌드 스크립트로 x64와 x86 독립 실행 파일을 만듭니다. LuaJIT 자체를 수정하지 않습니다. tests/observe.lua는 각 프로세스에서 GetACP와 시스템 LCID를 읽고 CP_ACP로 중국어 또는 한국어 바이트를 실제 왕복 변환합니다. 원본 → 프로필 사본 → 원본 순서로 검사합니다.

호스트의 기본 로캘을 바꾸지 않고 일회용 Windows Server Core 컨테이너를 준비합니다. 적용 전후 ACP는 936이어야 하며 관측한 시스템 LCID도 유지되어야 합니다. Windows 컨테이너에서는 ACP가 936이어도 시스템 LCID가 1033으로 보고될 수 있습니다. 이 환경은 한국어 IME나 사용자 데스크톱을 재현하지 않습니다.

별도 Windows 데스크톱 테스트는 테스트 전용 글꼴을 해당 프로세스에만 등록합니다. Unicode EDIT 왕복과 한글 글리프 존재는 필수입니다. ANSI EDIT 결과는 호환성 한계를 드러내기 위해 성공 여부와 실제 코드 포인트를 따로 출력합니다. 키보드 조합, 시각 품질, 게임은 검사하지 않습니다.

## 자체 앱의 내장 매니페스트

소스에서 다시 빌드할 수 있는 프로젝트에만 사용합니다. 프로젝트의 기존 매니페스트 XML을 입력하고 새 파일을 빌드 디렉터리에 생성하세요.

```powershell
.\engine\Set-KoreanProfile.ps1 .\tests\default.manifest .\build-ko.manifest
```

링커에 `/MANIFEST:EMBED /MANIFESTINPUT:build-ko.manifest`를 전달합니다. 원본의 다른 설정은 유지합니다. 이미 배포된 EXE, 서명된 바이너리, 타사 게임 파일을 편집하지 않습니다. 구체적인 빌드 예시는 `tests/link.cmd`에 있습니다.

## ANSI 바이트 처리

`engine/KoreanEdit.h`는 C++17용 헤더입니다. 자신의 UI 스레드가 만든 유니코드 EDIT에 CP949 바이트를 전달할 때 `cp949::write(edit, bytes)`, 읽을 때 `cp949::read(edit, bytes)`를 사용합니다. 두 함수 모두 성공 여부를 반환합니다. 잘못된 멀티바이트 입력, 문자열 내부의 NUL, CP949로 표현할 수 없는 유니코드는 실패로 처리합니다. 표준 ANSI 호출을 전역 변경하지 않으며 다른 앱에는 적용되지 않습니다.

같은 LuaJIT 소스와 라이브러리에 기본 및 한국어 매니페스트를 각각 내장해 두 실행 파일을 비교합니다. 테스트 프로그램은 시스템 기본 ACP 936과 프로세스 ACP 949 양쪽에서 원래 ANSI 호출 결과를 기록하고, 어댑터를 통한 문자 왕복을 별도로 검사합니다. 실제 IME 키 입력은 테스트 범위 밖입니다.

## 소스 없는 독립 실행 파일의 사본

수정이 허용된 서명 없는 일반 앱에만 사용합니다. PowerShell 7 및 Windows SDK의 x64 매니페스트 도구가 필요합니다. 원본은 읽기 전용으로 취급합니다. 새 사본의 내장 실행 매니페스트를 바꾸므로 **원본과 사본의 해시는 서로 다릅니다**. 실행 시 의존 DLL과 리소스가 필요한 프로그램은 먼저 독립된 테스트 폴더에 런타임 전체를 복사해 사용하세요.

```powershell
.\engine\New-KoreanCopy.ps1 -Source .\runtime\python.exe -Destination .\runtime\python-ko.exe
```

기존 출력 파일, 서명된 파일, 상승 권한이 필요한 앱, 알려진 메이플 런처와 클라이언트는 거절합니다. 임시 파일에서 작업 후 기존 권한 및 호환성 설정, 원본 해시를 확인하고 새 파일만 저장합니다. 자동 실행과 GUI 연동은 없습니다. 이름 의존성, 자체 무결성 검사, 추가 리소스가 있는 앱의 정상 실행은 보장하지 않습니다.

테스트는 uv가 배포하는 CPython 3.12.11 x64 사전 빌드 파일을 사용합니다. 소스를 다운로드하거나 Python을 컴파일하지 않습니다. 기본 Windows 러너의 1252 검사와 별개로 ACP 936 컨테이너에서 원본 → 사본 → 원본 순으로 GetACP 및 CP_ACP 문자 변환 결과를 검사합니다. ANSI 입력창의 동작은 프로세스 ACP와 별개입니다.

## 바이너리 무수정 시험 (6~9차)

Windows x64에서 본인이 테스트할 수 있는 앱을 대상으로 PowerShell 7에서 실행합니다.

```powershell
.\engine\New-UnchangedProfile.ps1 -Source .\example.exe -NewDirectory .\profile-ko
```

새 폴더에 EXE를 바이트 그대로 복사하고 그 옆에 외부 매니페스트를 생성합니다. 의존 라이브러리를 자동 복사하거나 프로그램을 자동 실행하지 않습니다. 독립 실행형 EXE가 아니면 별도 테스트 폴더에서 앱에 필요한 정식 런타임 구성도 준비하세요. 파일 생성 결과는 항상 미검증으로 표시합니다. 내장 설정이 우선하면 기본 ACP가 유지됩니다. 원본 경로와 사본 모두 해시를 검증하며 이전의 사본 편집 도구는 이 실험에서 호출하지 않습니다.

- 6차: 배포된 x64 CPython 및 MSYS2 LuaJIT과 일반 소스 빌드 LuaJIT을 구분합니다. 실제 자식 프로세스에서 GetACP, LCID와 문자 왕복을 확인합니다. 기본값 유지가 예상되는 음성 대조군도 포함합니다.
- 7차: 32비트 부모가 각각의 64비트 실행 파일을 호출하고 자식이 측정값을 보고합니다.
- 8차: 격리된 CI 환경에서 한글 자모 정규화, WM_CHAR, Unicode 클립보드 복사·붙여넣기를 확인합니다. 실제 IME 조합과 키보드 입력은 미검증입니다. 글리프 검사는 별도 Windows 데스크톱 작업입니다.
- 9차: Windows 도구 8종은 파일 또는 바이트 처리만 검사합니다. 이들 도구의 프로세스 ACP를 추정하지 않습니다.

작업 성공은 예상된 지원·미지원 결과와 무결성 검사가 일치했다는 뜻입니다. 모든 실행 파일에 한국어 설정이 적용됐다는 뜻은 아닙니다.

## 명시적 런타임 모듈 (Windows x64)

MSVC x64 개발자 명령 프롬프트에서 저장소 루트 기준으로 빌드합니다.

```cmd
cl /nologo /LD /MT /std:c++17 /EHsc engine\runtime.cpp /Fe:engine\LocaleRuntime.dll
```

Python 호스트에서 engine 폴더를 모듈 경로에 추가하고 `import locale_studio as ls` 후 `ls.decode(bytes.fromhex("c7d1b1db"))`, `ls.encode("한글")`을 호출합니다. DLL은 바인딩과 같은 폴더에 둡니다. 네이티브 호스트는 tests/runtime_check.lua의 호출 예시를 참조하세요.

호스트가 직접 선택한 구간에서 현재 스레드의 로캘을 한국어로 바꾸고 CP_THREAD_ACP를 사용합니다. 중첩 가능하며 진입과 종료는 반드시 같은 스레드에서 짝지어야 합니다. 해당 구간에서 다른 작업으로 전환하지 마세요. 시스템 로캘과 실행 파일을 바꾸지 않으며 GetACP나 CP_ACP를 가로채지 않습니다. 지원하지 않는 프로그램에 강제로 적용할 수 없습니다.

CI는 모듈 호출 중 GetACP 결과를 process949로 별도 기록합니다. 변환 테스트 성공은 프로세스 ACP 전환 성공을 뜻하지 않습니다.
