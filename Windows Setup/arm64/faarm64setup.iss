
; ======================================================
; Fluffy Adventure - Instalador oficial ARM64
; ======================================================

#define MyAppName "Fluffy Adventure"
#define MyAppVersion "1.1.1"
#define MyAppPublisher "Fluffy Studios"
#define MyAppExeName "Fluffy Adventure.exe"

[Setup]
AppId={{F3E5A8D2-9A0C-4F3E-9B77-FLUFFYADVENTURE-ARM64}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
UninstallDisplayName={#MyAppName}
PrivilegesRequired=admin

DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName=Fluffy Studios

UninstallDisplayIcon={app}\{#MyAppExeName}

SetupIconFile=C:\Users\diego\Documents\Fluffy-Adventure-main\Logos\Aplicativo\icon.ico
LicenseFile=C:\Users\diego\Documents\Fluffy-Adventure-main\LICENSE

OutputDir=output
OutputBaseFilename=FluffyAdventure_Setup_ARM64_{#MyAppVersion}

Compression=lzma
SolidCompression=yes

; Aparência moderna com tema claro/escuro automático
WizardStyle=modern dynamic

DisableProgramGroupPage=yes

UsePreviousAppDir=yes
CloseApplications=yes
RestartApplications=yes

MinVersion=10.0

ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64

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

; EXECUTÁVEL PRINCIPAL ARM64
Source: "C:\Users\diego\Documents\Fluffy-Adventure-main\Executaveis\Windows\arm64\Fluffy Adventure.exe"; \
    DestDir: "{app}"; \
    Flags: ignoreversion overwritereadonly

; ÍCONE
Source: "C:\Users\diego\Documents\Fluffy-Adventure-main\Logos\Aplicativo\icon.ico"; \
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
; EXECUTAR AO FINAL
; ======================================================

[Run]

Filename: "{app}\{#MyAppExeName}"; \
    Description: "{cm:LaunchProgram,{#MyAppName}}"; \
    Flags: nowait postinstall skipifsilent
