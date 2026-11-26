class_name TurnClock
extends RefCounted
## Relógio da distorção espaço-tempo: 10 minutos por turno, 7 dias (1008 turnos).

var turno := 0


func avancar(quantidade := 1) -> void:
    turno += maxi(0, quantidade)


func finalizado() -> bool:
    return turno >= Consts.TURNOS_TOTAL


func minutos_totais() -> int:
    return turno * Consts.MINUTOS_POR_TURNO


func minutos_exibidos() -> int:
    # O último instante válido é o fim do Dia 7: 23:59, nunca 00:00 de um Dia 8.
    return mini(minutos_totais(), Consts.DIAS_TOTAL * 1440 - 1)


func dia() -> int:
    return floori(float(minutos_exibidos()) / 1440.0) + 1


func hora() -> int:
    return floori(float(minutos_exibidos()) / 60.0) % 24


func minuto() -> int:
    return minutos_exibidos() % 60


func texto_dia() -> String:
    return "Dia %d/%d" % [dia(), Consts.DIAS_TOTAL]


func texto_hora() -> String:
    return "%02d:%02d" % [hora(), minuto()]


func texto_relogio() -> String:
    return "%s - %s" % [texto_dia(), texto_hora()]


func horas_decorridas() -> float:
    return float(minutos_totais()) / 60.0
