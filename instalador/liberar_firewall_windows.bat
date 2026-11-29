@echo off
setlocal EnableExtensions
title Liberar o app do celular no Firewall
cd /d "%~dp0.."
set "ERRO=0"
rem Precisa de administrador: se nao for, pede elevacao (UAC) e roda de novo.
net session >nul 2>&1
if errorlevel 1 (
    echo Pedindo permissao de administrador...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs -Wait"
    goto :eof
)
rem O Windows cria regras de BLOQUEIO para o Python se alguem clicou em Cancelar no aviso do Firewall,
rem e bloqueio vence liberacao. Remove as regras do Python da ferramenta e cria a liberacao por porta.
if exist ".venv\Scripts\python.exe" (
    for /f "delims=" %%p in ('".venv\Scripts\python.exe" -c "import sys; print(sys._base_executable)"') do (
        netsh advfirewall firewall delete rule name=all program="%%p" >nul 2>&1
    )
)
netsh advfirewall firewall delete rule name="Gestao Industrial - celular" >nul 2>&1
netsh advfirewall firewall add rule name="Gestao Industrial - celular" dir=in action=allow protocol=TCP localport=8443,8080 profile=domain,private
if errorlevel 1 (
    echo Nao foi possivel criar a regra. Peca a TI para liberar as portas TCP 8443 e 8080 de entrada.
    set "ERRO=1"
) else (
    echo Firewall liberado: portas 8443 e 8080, redes de dominio e privadas.
    echo Se a rede Wi-Fi deste computador estiver como "Publica", mude para "Privada" nas configuracoes de rede.
)
if not defined GESTAO_SEM_PERGUNTAS pause
endlocal & exit /b %ERRO%
