class_name Armadilha
extends RefCounted
## Armadilha de caçador: invisível até ser revelada ou disparada.

var celula := Vector2i.ZERO
var tipo := "sangramento"
var revelada := false
var ativa := true


func descricao() -> String:
    return "Armadilha de Espinhos" if tipo == "sangramento" else "Armadilha de Urso"
