@echo off
cd /d "C:\Users\downl\Documents\New project\artex-mirror"
set ARTEX_PG_DSN=postgres://artex:***@127.0.0.1:5432/artex?sslmode=disable
set ARTEX_ADDR=:8788
set ARTEX_SKILL_DIR=C:\Users\downl\Documents\New project\artex-mirror\skills
set ARTEX_PROXY=
set DOCKER_DATA_ROOT=H:/Hermes/DockerData/disk
start "" ".\artex.exe"
