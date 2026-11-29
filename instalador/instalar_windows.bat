@echo off
setlocal EnableExtensions
chcp 65001 >nul
title Instalador - Ferramenta de Gestao Industrial
cd /d "%~dp0.."

echo.
echo  ==========================================================
echo   Ferramenta de Gestao Industrial - instalacao
echo  ==========================================================
echo.

rem ---------------------------------------------------------- 1. Python 3.11, 3.12 ou 3.13
rem So versoes com pacotes prontos (DuckDB, pyarrow). Python mais novo que 3.13 obriga a compilar e falha.
rem Cada candidato so e aceito se a versao REAL dele estiver entre 3.11 e 3.13. Nao basta "py -3.13" rodar:
rem o gerenciador de instalacao do Python 3.14+ pode atender "py -3.13" com outra versao (visto em campo: 3.15.2).
set "PY="
for %%v in (3.13 3.12 3.11) do (
    if not defined PY call :testar_python py -%%v
)
if not defined PY call :testar_python python
if not defined PY (
    echo  [1/4] Python 3.11, 3.12 ou 3.13 nao encontrado.
    echo        Versoes mais novas que 3.13 ainda nao funcionam com a ferramenta.
    where winget >nul 2>&1
    if errorlevel 1 (
        echo.
        echo  Instale o Python 3.12 em https://www.python.org/downloads/release/python-3129/
        echo  e MARQUE a opcao "Add python.exe to PATH". Depois rode este instalador de novo.
        goto :falha
    )
    echo        Instalando o Python 3.12 pelo winget. Aceite as perguntas que aparecerem.
    winget install -e --id Python.Python.3.12 --accept-source-agreements --accept-package-agreements
    if errorlevel 1 (
        echo.
        echo  A instalacao do Python falhou. Instale o 3.12 em https://www.python.org/downloads/release/python-3129/
        goto :falha
    )
    echo.
    echo  Python instalado. FECHE esta janela e rode o instalador de novo
    echo  para o Windows reconhecer o Python recem-instalado.
    goto :fim
)
for /f "delims=" %%v in ('%PY% -c "import platform; print(platform.python_version())"') do set "PYVER=%%v"
echo  [1/4] Python %PYVER% encontrado.

rem ---------------------------------------------------------- 2. ambiente isolado
if exist ".venv\Scripts\python.exe" (
    ".venv\Scripts\python.exe" -c "import sys; sys.exit(0 if (3, 11) <= sys.version_info[:2] <= (3, 13) else 1)" >nul 2>&1
    if errorlevel 1 (
        echo  [2/4] Ambiente anterior com Python incompativel: recriando...
        rmdir /s /q .venv
    )
)
if not exist ".venv\Scripts\python.exe" (
    echo  [2/4] Criando o ambiente da ferramenta...
    %PY% -m venv .venv
    if errorlevel 1 goto :falha
) else (
    echo  [2/4] Ambiente da ferramenta ja existe.
)

rem ---------------------------------------------------------- 3. bibliotecas
echo  [3/4] Instalando as bibliotecas (precisa de internet; pode levar alguns minutos)...
".venv\Scripts\python.exe" -m pip install --upgrade pip --quiet
if errorlevel 1 goto :falha
".venv\Scripts\python.exe" -m pip install -r requirements.txt --quiet
if errorlevel 1 goto :falha

rem evita a pergunta de e-mail do Streamlit na primeira abertura
if not exist "%USERPROFILE%\.streamlit\credentials.toml" (
    if not exist "%USERPROFILE%\.streamlit" mkdir "%USERPROFILE%\.streamlit"
    > "%USERPROFILE%\.streamlit\credentials.toml" (
        echo [general]
        echo email = ""
    )
)

rem ---------------------------------------------------------- 4. atalho na area de trabalho
echo  [4/4] Criando o atalho "Gestao Industrial" na area de trabalho...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=[Environment]::GetFolderPath('Desktop'); $s=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'Gestao Industrial.lnk')); $s.TargetPath='%~dp0iniciar_windows.bat'; $s.WorkingDirectory='%~dp0..'; $s.Save()" >nul 2>&1
if errorlevel 1 echo        Nao foi possivel criar o atalho. Use instalador\iniciar_windows.bat.

rem ---------------------------------------------------------- 5. celular: liberar no Firewall (pede administrador)
echo.
if defined GESTAO_SEM_PERGUNTAS goto :cenario
choice /c SN /m " Liberar o app do CELULAR no Firewall do Windows agora (pede senha de administrador)"
if errorlevel 2 (
    echo        Depois, rode instalador\liberar_firewall_windows.bat ou peca a TI.
    goto :cenario
)
call "%~dp0liberar_firewall_windows.bat"

:cenario
echo.
if defined GESTAO_SEM_PERGUNTAS goto :carregar
choice /c SN /m " Carregar o cenario de TREINAMENTO (dados ficticios) agora"
if errorlevel 2 goto :pronto
:carregar
echo  Carregando o cenario ficticio (cerca de 1 minuto)...
".venv\Scripts\python.exe" -m app.admin carregar-simulacao --usuario instalador
if errorlevel 1 echo  O cenario nao carregou. A ferramenta funciona mesmo assim.

:pronto
echo.
echo  ==========================================================
echo   Instalacao concluida.
echo   Para abrir: clique duas vezes no atalho "Gestao Industrial"
echo   na area de trabalho (ou em instalador\iniciar_windows.bat).
echo  ==========================================================
goto :fim

:falha
echo.
echo  A instalacao NAO terminou. Copie as mensagens acima e envie ao administrador.

:fim
echo.
if not defined GESTAO_SEM_PERGUNTAS pause
endlocal
exit /b

rem ---------------------------------------------------------- sub-rotina: aceita o Python so se for 3.11 a 3.13
:testar_python
%* -c "import sys; sys.exit(0 if (3, 11) <= sys.version_info[:2] <= (3, 13) else 1)" >nul 2>&1
if not errorlevel 1 set "PY=%*"
exit /b 0
