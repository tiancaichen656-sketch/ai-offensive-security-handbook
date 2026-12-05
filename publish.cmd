@echo off
chcp 65001 >nul
title 发布 ai-offensive-security-handbook
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0publish.ps1"
echo.
pause