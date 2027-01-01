@echo off
rem Opens the Cherry Grade overlay. It closes by itself when the game closes.
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File "%~dp0Cherry Grade.ps1"
