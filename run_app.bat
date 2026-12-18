@echo off
chcp 65001 >nul
cd /d "%~dp0"

set "SILENT=0"
if /I "%~1"=="silent" set "SILENT=1"

where npm >nul 2>&1
if errorlevel 1 (
  if "%SILENT%"=="1" (
    msg * "npm が見つかりません。Node.js をインストールしてください。"
  ) else (
    echo [エラー] npm が見つかりません。
    echo Node.js をインストールしてから、もう一度実行してください。
    echo https://nodejs.org/
    pause
  )
  exit /b 1
)

if not exist "node_modules\" (
  if not "%SILENT%"=="1" echo 初回セットアップ: npm install を実行します...
  call npm install
  if errorlevel 1 (
    if "%SILENT%"=="1" (
      msg * "npm install に失敗しました。"
    ) else (
      echo [エラー] npm install に失敗しました。
      pause
    )
    exit /b 1
  )
)

if not "%SILENT%"=="1" (
  if not exist "backend\.venv\Scripts\python.exe" (
    echo [ヒント] Python 仮想環境がありません。
    echo README の初回セットアップ（python -m venv / pip install）を先に行ってください。
    echo.
  )
)

if not "%SILENT%"=="1" (
  echo 古い常駐プロセスがあれば終了します...
  echo （管理者で残っている場合は UAC 確認が出ることがあります）
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\stop_dev_electron.ps1"
if errorlevel 1 (
  if not "%SILENT%"=="1" (
    echo.
    echo [注意] 古いプロセスを消しきれませんでした。
    echo 画面右下トレイの「パソコンちぇっ君」を右クリック →「終了」してから再実行してください。
    echo.
    pause
  )
)

set "LOGDIR=%LOCALAPPDATA%\PCHealthChecker"
if not exist "%LOGDIR%" mkdir "%LOGDIR%" >nul 2>&1
set "LOG=%LOGDIR%\dev-launch.log"

set "ELECTRON=%~dp0node_modules\electron\dist\electron.exe"
if not exist "%ELECTRON%" (
  if "%SILENT%"=="1" (
    msg * "Electron が見つかりません。npm install を実行してください。"
  ) else (
    echo [エラー] Electron が見つかりません。先に npm install を実行してください。
    pause
  )
  exit /b 1
)

rem 普段の起動はビルド済み画面。Vite 開発サーバーは常駐させない。
rem ソースの方が新しいときだけビルドし直す（毎回だと起動が遅くなる）。
set "NEEDBUILD=0"
if not exist "dist\index.html" set "NEEDBUILD=1"
if not exist "dist-electron\main.js" set "NEEDBUILD=1"
if "%NEEDBUILD%"=="0" (
  powershell -NoProfile -Command "$src=(Get-ChildItem -Path electron,src -Recurse -File -Include *.ts,*.tsx,*.css | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime; $out=(Get-Item dist\index.html,dist-electron\main.js | Sort-Object LastWriteTime | Select-Object -First 1).LastWriteTime; if ($src -gt $out) { exit 2 } else { exit 0 }"
  if errorlevel 2 set "NEEDBUILD=1"
)
if "%NEEDBUILD%"=="1" goto needbuild
goto launch

:needbuild
if not "%SILENT%"=="1" echo 画面ファイルが無いので、先に npm run build します...
if "%SILENT%"=="1" (
  call npm run build >> "%LOG%" 2>&1
) else (
  call npm run build
)
if errorlevel 1 (
  if "%SILENT%"=="1" (
    msg * "画面のビルドに失敗しました。ログを確認してください。"
  ) else (
    echo [エラー] npm run build に失敗しました。
    pause
  )
  exit /b 1
)

:launch
rem start で切り離す。npm やこのコンソールを起動中ずっと残さない。
if not "%SILENT%"=="1" (
  echo ビルド済みの画面で起動します。
  echo この黒い画面は閉じて大丈夫です。アプリはトレイに残ります。
  echo コードを直しながら見るときは、別途 npm run dev を使ってください。
  echo.
)
start "" "%ELECTRON%" .
exit /b 0
