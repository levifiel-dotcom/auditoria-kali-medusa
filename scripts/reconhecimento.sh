#!/usr/bin/env bash
# Reconhecimento básico de um único alvo privado do laboratório.
# Uso: ./scripts/reconhecimento.sh 192.168.56.101
set -euo pipefail

TARGET="${1:-}"
if [[ -z "$TARGET" ]]; then
  echo "Uso: $0 <IP_PRIVADO_DA_VM_ALVO>"
  exit 1
fi

if [[ ! "$TARGET" =~ ^192\.168\.56\.[0-9]{1,3}$ ]]; then
  echo "Por segurança, este exemplo aceita somente IPs no intervalo 192.168.56.0/24."
  exit 1
fi

echo "[+] Verificando somente FTP e SMB em $TARGET"
nmap -sV -p 21,139,445 "$TARGET"
