class_name NoiseUtil
extends RefCounted
## Ruído determinístico (sem RandomNumberGenerator) para caverna e texturas.


static func hash01(x: int, y: int, semente: int) -> float:
    var h := x * 374761393 + y * 668265263 + semente * 144665
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return float(h & 0xFFFF) / 65535.0


static func ruido(x: float, y: float, semente: int) -> float:
    var xi := int(floor(x))
    var yi := int(floor(y))
    var xf := x - float(xi)
    var yf := y - float(yi)
    xf = xf * xf * (3.0 - 2.0 * xf)
    yf = yf * yf * (3.0 - 2.0 * yf)
    var v00 := hash01(xi, yi, semente)
    var v10 := hash01(xi + 1, yi, semente)
    var v01 := hash01(xi, yi + 1, semente)
    var v11 := hash01(xi + 1, yi + 1, semente)
    var a := lerpf(v00, v10, xf)
    var b := lerpf(v01, v11, xf)
    return lerpf(a, b, yf)


static func fbm(x: float, y: float, semente: int) -> float:
    var total := 0.0
    total += ruido(x, y, semente) * 0.55
    total += ruido(x * 2.13, y * 2.13, semente + 17) * 0.3
    total += ruido(x * 4.37, y * 4.37, semente + 41) * 0.15
    return total
