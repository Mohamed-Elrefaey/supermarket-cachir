; VelocityPOS-Setup.iss
; ملف تثبيت Velocity POS — جاهز للترجمة بـ Inno Setup 6.
; يضم البرنامج كامل + مكتبات التشغيل (MSVC) داخل المجلد، فيعمل على أي جهاز Windows
; نظيف من غير الحاجة لتثبيت أي شيء إضافي.
;
; للترجمة:
;   flutter build windows --release
;   "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\VelocityPOS-Setup.iss
; الناتج: installer\output\VelocityPOS-Setup-v1.0.0.exe

#define MyAppName "MarketPOS"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Cortex Studio"
#define MyAppURL "https://cortexstudio.com"
#define MyAppExeName "pos_supermarket.exe"
#define MyAppIcon "assets\icon.ico"

[Setup]
AppId={{8F3B1C2E-7A14-4D9B-9E55-2C7A0E5F1B30}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir=output
OutputBaseFilename=MarketPOS-Setup-v{#MyAppVersion}
SetupIconFile={#MyAppIcon}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64compatible
ArchitecturesAllowed=x64compatible
MinVersion=10.0
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
; يمنع التثبيت أثناء تشغيل البرنامج (التطبيق ينشئ هذا الـ mutex عند الإقلاع).
AppMutex=MarketPOSMutex

[Languages]
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "إنشاء اختصار على سطح المكتب"; GroupDescription: "اختصارات إضافية:"
Name: "startupicon"; Description: "تشغيل البرنامج عند بدء Windows"; GroupDescription: "إعدادات إضافية:"; Flags: unchecked

[Files]
; مخرجات الـ release بالكامل (التطبيق + مكتبات Flutter/الإضافات + مكتبات MSVC + البيانات).
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\إلغاء تثبيت {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{commondesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon
Name: "{commonstartup}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: startupicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "تشغيل {#MyAppName} الآن"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; حذف ملفات البرنامج فقط — بيانات العميل في %APPDATA% تبقى آمنة ولا تُحذف.
Type: filesandordirs; Name: "{app}"

[Code]
// إنشاء مجلدات بيانات المستخدم بعد التثبيت.
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    ForceDirectories(ExpandConstant('{userappdata}\MarketPOS\backups'));
    ForceDirectories(ExpandConstant('{userappdata}\MarketPOS\data'));
  end;
end;
