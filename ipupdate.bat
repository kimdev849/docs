@echo off
set updateCommand="curl https://api.dnsexit.com/dns/ud/?apikey=e3rrIIS47QVL1v38dcwX4y7291E9cn -d host=api.2bd.net"
rem Créez une tâche planifiée qui s'exécute toutes les 12 minutes pour l'API locale.
schtasks /create /tn "Mise à jour IP API GoLivra" /tr %updateCommand% /sc minute /mo 12 /ru SYSTEM /f
echo Tâche de mise à jour IP pour l'API (api.2bd.net) créée avec succès.
pause
