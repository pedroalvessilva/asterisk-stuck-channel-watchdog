#!/bin/bash
# watchdog_canais_presos.sh
# Derruba canais presos em Ring/Ringing ha mais de LIMIT segundos (canais "zumbi").
# Sintoma que resolve: ramal aparece OCUPADO para quem liga, nao recebe chamadas,
# mas consegue discar normalmente.
#
# Uso (cron do root, a cada 5 min):
#   */5 * * * * /scripts/watchdog_canais_presos.sh

LIMIT=${LIMIT:-21600}                      # 6h - nada legitimo fica tocando tanto tempo
LOG=${LOG:-/var/log/asterisk/watchdog_presos.log}
DRY_RUN=${DRY_RUN:-0}                      # DRY_RUN=1 so registra, nao derruba
NOW=$(date '+%Y-%m-%d %H:%M:%S')

# core show channels concise: campos separados por '!'
# canal!contexto!exten!prio!estado!app!data!callerid!conta!peer!ama!duracao!bridge!uniqueid
asterisk -rx "core show channels concise" | while IFS='!' read -r chan ctx exten prio state app data cid acct peer ama dur bridge uid rest; do
  [ -z "$chan" ] && continue
  case "$dur" in *[!0-9]*|"") continue;; esac
  if { [ "$state" = "Ring" ] || [ "$state" = "Ringing" ]; } && [ "$dur" -gt "$LIMIT" ]; then
    if [ "$DRY_RUN" = "1" ]; then
      echo "$NOW  DRY-RUN state=$state dur=${dur}s chan=$chan" >> "$LOG"
    else
      asterisk -rx "channel request hangup $chan" >/dev/null 2>&1
      echo "$NOW  HANGUP state=$state dur=${dur}s chan=$chan" >> "$LOG"
    fi
  fi
done
