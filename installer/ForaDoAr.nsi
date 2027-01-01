; Instalador do Fora do Ar. Instala só para o usuário atual: não pede senha de administrador.
Unicode true
!include "MUI2.nsh"
!define NOME "Fora do Ar"
!define CHAVE "Software\Microsoft\Windows\CurrentVersion\Uninstall\ForaDoAr"

Name "${NOME}"
OutFile "${SAIDA}"
InstallDir "$LOCALAPPDATA\Programs\ForaDoAr"
InstallDirRegKey HKCU "${CHAVE}" "InstallLocation"
RequestExecutionLevel user
SetCompressor /SOLID lzma
SetCompressorDictSize 32
VIProductVersion "${VERSAO}.0"
VIAddVersionKey /LANG=1046 "ProductName" "${NOME}"
VIAddVersionKey /LANG=1046 "FileDescription" "Instalador do ${NOME}"
VIAddVersionKey /LANG=1046 "FileVersion" "${VERSAO}"
VIAddVersionKey /LANG=1046 "LegalCopyright" ""

!define MUI_ICON "fora_do_ar.ico"
!define MUI_UNICON "fora_do_ar.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\Atualizador.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Abrir o ${NOME} agora"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"

Section "Jogo"
  ; Instalando por cima: fecha o jogo antes de trocar os arquivos
  nsExec::Exec 'taskkill /F /IM ForaDoAr.exe'
  Pop $0
  Sleep 400
  SetOutPath "$INSTDIR"
  File "${PASTA}\Atualizador.exe"
!ifdef LEVE
  ; Instalador leve: o Atualizador baixa o jogo na primeira vez, com barra de progresso
  Delete "$INSTDIR\versao.json"
!else
  File "${PASTA}\ForaDoAr.exe"
  File "${PASTA}\ForaDoAr.pck"
  File "${PASTA}\versao.json"
!endif
  File "fora_do_ar.ico"
  CreateShortCut "$SMPROGRAMS\${NOME}.lnk" "$INSTDIR\Atualizador.exe" "" "$INSTDIR\fora_do_ar.ico" 0
  CreateShortCut "$DESKTOP\${NOME}.lnk" "$INSTDIR\Atualizador.exe" "" "$INSTDIR\fora_do_ar.ico" 0
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  WriteRegStr HKCU "${CHAVE}" "DisplayName" "${NOME}"
  WriteRegStr HKCU "${CHAVE}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${CHAVE}" "DisplayIcon" "$INSTDIR\fora_do_ar.ico"
  WriteRegStr HKCU "${CHAVE}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegDWORD HKCU "${CHAVE}" "NoModify" 1
  WriteRegDWORD HKCU "${CHAVE}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  nsExec::Exec 'taskkill /F /IM ForaDoAr.exe'
  Pop $0
  Sleep 400
  Delete "$DESKTOP\${NOME}.lnk"
  Delete "$SMPROGRAMS\${NOME}.lnk"
  ; Apaga só o que é do jogo: a pessoa pode ter escolhido uma pasta com outras coisas
  Delete "$INSTDIR\ForaDoAr.exe"
  Delete "$INSTDIR\ForaDoAr.pck"
  Delete "$INSTDIR\Atualizador.exe"
  Delete "$INSTDIR\ForaDoAr.exe.velho"
  Delete "$INSTDIR\ForaDoAr.pck.velho"
  Delete "$INSTDIR\Atualizador.exe.velho"
  Delete "$INSTDIR\versao.json"
  Delete "$INSTDIR\atualizador.log"
  Delete "$INSTDIR\fora_do_ar.ico"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${CHAVE}"
SectionEnd
