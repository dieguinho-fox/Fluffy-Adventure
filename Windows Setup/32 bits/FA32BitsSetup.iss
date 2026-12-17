
; ======================================================
; Fluffy Adventure - Instalador oficial 32 bits
; ======================================================

#define MyAppName "Fluffy Adventure"
#define MyAppVersion "1.1.1"
#define MyAppPublisher "Fluffy Studios"
#define MyAppExeName "Fluffy Adventure.exe"

[Setup]
AppId={{F3E5A8D2-9A0C-4F3E-9B77-FLUFFYADVENTURE-X86}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
UninstallDisplayName={#MyAppName}
PrivilegesRequired=admin

DefaultDirName={autopf32}\{#MyAppName}
DefaultGroupName=Fluffy Studios

UninstallDisplayIcon={app}\{#MyAppExeName}

SetupIconFile=C:\Users\Diego\Documents\Fluffy-Adventure-main\Logos\Aplicativo\icon.ico
LicenseFile=C:\Users\Diego\Documents\Fluffy-Adventure-main\LICENSE

OutputDir=output
OutputBaseFilename=FluffyAdventure_Setup_x86_{#MyAppVersion}

Compression=lzma
SolidCompression=yes

; Aparência moderna com tema claro/escuro automático
WizardStyle=modern dynamic

DisableProgramGroupPage=yes

UsePreviousAppDir=yes
CloseApplications=yes
RestartApplications=yes
MinVersion=10.0

; Compatibilidade com Windows x86 e x64
ArchitecturesAllowed=x86 x64compatible
ArchitecturesInstallIn64BitMode=

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "portuguese"; MessagesFile: "compiler:Languages\Portuguese.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"
Name: "japanese"; MessagesFile: "compiler:Languages\Japanese.isl"

[Tasks]

; ÍCONE NA ÁREA DE TRABALHO
Name: "desktopicon"; \
    Description: "{cm:CreateDesktopIcon}"; \
    GroupDescription: "Atalhos:"; \
    Flags: unchecked

; PASTA FLUFFY STUDIOS NO MENU INICIAR
Name: "startmenu"; \
    Description: "Criar pasta Fluffy Studios no Menu Iniciar"; \
    GroupDescription: "Atalhos:"; \
    Flags: checkedonce

; ======================================================
; ARQUIVOS
; ======================================================

[Files]

; EXECUTÁVEL PRINCIPAL 32 BITS
Source: "C:\Users\Diego\Documents\Fluffy-Adventure-main\Executaveis\Windows\32 bits\Fluffy Adventure.exe"; \
    DestDir: "{app}"; \
    Flags: ignoreversion overwritereadonly

; ÍCONE
Source: "C:\Users\Diego\Documents\Fluffy-Adventure-main\Logos\Aplicativo\icon.ico"; \
    DestDir: "{app}\assets"; \
    Flags: ignoreversion overwritereadonly

; ======================================================
; ATALHOS
; ======================================================

[Icons]

; MENU INICIAR
Name: "{group}\{#MyAppName}"; \
    Filename: "{app}\{#MyAppExeName}"; \
    IconFilename: "{app}\assets\icon.ico"; \
    Tasks: startmenu

; ÁREA DE TRABALHO
Name: "{autodesktop}\{#MyAppName}"; \
    Filename: "{app}\{#MyAppExeName}"; \
    IconFilename: "{app}\assets\icon.ico"; \
    Tasks: desktopicon

; ======================================================
; REGISTRY
; ======================================================

[Registry]

Root: HKLM; Subkey: "Software\Fluffy Studios\Fluffy Adventure"; \
ValueType: string; ValueName: "Version"; ValueData: "{#MyAppVersion}"; \
Flags: uninsdeletekey

Root: HKLM; Subkey: "Software\Fluffy Studios\Fluffy Adventure"; \
ValueType: string; ValueName: "InstallPath"; ValueData: "{app}"; \
Flags: uninsdeletekey

; ======================================================
; EXECUTAR AO FINAL
; ======================================================

[Run]

Filename: "{app}\{#MyAppExeName}"; \
    Description: "{cm:LaunchProgram,{#MyAppName}}"; \
    Flags: nowait postinstall skipifsilent
