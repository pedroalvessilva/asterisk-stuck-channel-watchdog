# asterisk-stuck-channel-watchdog

Watchdog em Bash que derruba **canais presos em estado Ring/Ringing** no Asterisk (Issabel/FreePBX).

## O problema

Ramais começavam a aparecer como **ocupados** para quem ligava: a pessoa não recebia nenhuma chamada, mas conseguia discar para fora normalmente. Reiniciar o PBX ou recriar o ramal resolvia por algumas horas, e o problema voltava.

## A causa

Rodando `asterisk -rx "core show channels verbose"`, apareciam canais tocando havia **centenas de horas** (ex.: 832h). Eram pernas de chamadas, quase sempre envolvendo ATAs em `chan_sip`, que travaram em `Ring` e nunca foram derrubadas.

Como o Asterisk considera os dois ramais da chamada "em uso", toda nova ligação para eles caía em ocupado.

O `rtptimeout` do chan_sip não pega esse caso, porque só age em chamada atendida (`Up`, com mídia), não em `Ring`.

## A solução

Um script no cron que, a cada 5 minutos:

1. lê `core show channels concise`;
2. encontra canais em `Ring`/`Ringing` com duração acima de `LIMIT` (padrão 6h);
3. derruba com `channel request hangup` e registra em log.

Chamadas reais (estado `Up`) nunca são tocadas. Nenhuma chamada legítima fica tocando por horas, então o risco de derrubar algo válido é zero.

## Instalação

```bash
cp watchdog_canais_presos.sh /scripts/
chmod +x /scripts/watchdog_canais_presos.sh

# teste sem derrubar nada
DRY_RUN=1 /scripts/watchdog_canais_presos.sh
cat /var/log/asterisk/watchdog_presos.log

# cron do root
(crontab -l; echo '*/5 * * * * /scripts/watchdog_canais_presos.sh') | crontab -
```

## Configuração

| Variável | Padrão | Descrição |
|---|---|---|
| `LIMIT` | `21600` | segundos em Ring antes de derrubar |
| `LOG` | `/var/log/asterisk/watchdog_presos.log` | arquivo de log |
| `DRY_RUN` | `0` | `1` = só registra, não derruba |

## Observação

Canais `Message/ast_msg_queue` presos em `PlayTones congestion` não saem com `channel request hangup`, só com restart do Asterisk. Eles não travam ramal, então o script ignora.

Testado em Asterisk 18 (Issabel, Rocky Linux 8).
