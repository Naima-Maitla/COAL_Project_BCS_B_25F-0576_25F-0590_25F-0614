@echo off
if not exist build mkdir build
nasm -f bin src\mario.asm -o build\MARIO.COM
if errorlevel 1 (echo BUILD FAILED) else (echo BUILD OK)