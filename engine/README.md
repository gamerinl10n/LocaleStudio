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
